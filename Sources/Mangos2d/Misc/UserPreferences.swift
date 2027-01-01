import Foundation
import Synchronization

/// A preferences storage system that mimics iOS UserDefaults API.
///
/// Stores preferences as JSON on the filesystem using SDL's preference path.
/// Changes are automatically saved to disk with debouncing to batch rapid writes.
///
/// ## Usage
///
/// ```swift
/// // Register defaults
/// UserPreferences.standard.register(defaults: [
///     "soundEnabled": true,
///     "musicVolume": 0.8
/// ])
///
/// // Set values
/// UserPreferences.standard.set(false, forKey: "soundEnabled")
/// UserPreferences.standard.set("Player1", forKey: "playerName")
///
/// // Get values
/// let soundEnabled = UserPreferences.standard.bool(forKey: "soundEnabled")
/// let playerName = UserPreferences.standard.string(forKey: "playerName")
///
/// // Force an immediate save (rarely needed; the engine also saves on background/quit)
/// UserPreferences.standard.save()
/// ```
@MainActor
public final class UserPreferences {
    /// The shared preferences instance.
    public static let standard = UserPreferences()

    /// Where preferences are saved, or nil if the device has no folder for them, in which case they only last
    /// until the game quits.
    private let storage: FileStorage?
    private var defaults: [String: Sendable] = [:]
    private var values: [String: Sendable] = [:]
    /// The number of changes, so that an older version of the values never replaces a newer one on disk.
    private var revision = 0
    private var saveTask: Task<Void, Never>?

    internal convenience init() {
        do {
            let prefPath = try sdl.getPrefPath(org: Director.shared.orgName, app: Director.shared.appName)
            self.init(filePath: prefPath + "preferences.json")
        } catch {
            logError("No folder to save preferences in, they will be lost when the game quits: \(error)")
            self.init(storage: nil)
        }
    }

    internal convenience init(filePath: String) {
        self.init(storage: FileStorage(filePath: filePath))
    }

    private init(storage: FileStorage?) {
        self.storage = storage
        values = storage?.load() ?? [:]
    }

    // MARK: - Register Defaults

    /// Registers default values for keys.
    ///
    /// These defaults are returned when a key hasn't been set yet.
    /// Registered defaults are not persisted to disk.
    ///
    /// - Parameter defaults: A dictionary of default values.
    public func register(defaults: [String: Any]) {
        for (key, value) in defaults {
            self.defaults[key] = jsonSendable(value, forKey: key)
        }
    }

    // MARK: - Set Methods

    /// Sets a Boolean value for the specified key.
    public func set(_ value: Bool, forKey key: String) {
        setValue(value, forKey: key)
    }

    /// Sets an integer value for the specified key.
    public func set(_ value: Int, forKey key: String) {
        setValue(value, forKey: key)
    }

    /// Sets a double value for the specified key.
    ///
    /// The value must be finite, as JSON can't store NaN or infinity.
    public func set(_ value: Double, forKey key: String) {
        setValue(jsonSendable(value, forKey: key), forKey: key)
    }

    /// Sets a string value for the specified key.
    public func set(_ value: String, forKey key: String) {
        setValue(value, forKey: key)
    }

    /// Sets an array for the specified key.
    public func set(_ value: [Any], forKey key: String) {
        setValue(jsonSendable(value, forKey: key), forKey: key)
    }

    /// Sets a dictionary for the specified key.
    public func set(_ value: [String: Any], forKey key: String) {
        setValue(jsonSendable(value, forKey: key), forKey: key)
    }

    // MARK: - Get Methods

    /// Returns the Boolean value for the specified key.
    ///
    /// Returns the registered default if the key doesn't exist, otherwise false.
    public func bool(forKey key: String) -> Bool {
        guard let value = getValue(forKey: key) else { return false }
        guard let boolValue = value as? Bool else {
            typeMismatch(value, forKey: key, expected: "Bool")
        }
        return boolValue
    }

    /// Returns the integer value for the specified key.
    ///
    /// Returns the registered default if the key doesn't exist, otherwise 0. A double is converted if it's a whole
    /// number.
    public func integer(forKey key: String) -> Int {
        guard let value = getValue(forKey: key) else { return 0 }
        guard let intValue = value as? Int ?? (value as? Double).flatMap(Int.init(exactly:)) else {
            typeMismatch(value, forKey: key, expected: "Int")
        }
        return intValue
    }

    /// Returns the double value for the specified key.
    ///
    /// Returns the registered default if the key doesn't exist, otherwise 0.0.
    public func double(forKey key: String) -> Double {
        guard let value = getValue(forKey: key) else { return 0.0 }
        guard let doubleValue = value as? Double ?? (value as? Int).map(Double.init) else {
            typeMismatch(value, forKey: key, expected: "Double")
        }
        return doubleValue
    }

    /// Returns the string value for the specified key.
    ///
    /// Returns the registered default if the key doesn't exist, otherwise nil.
    public func string(forKey key: String) -> String? {
        guard let value = getValue(forKey: key) else { return nil }
        guard let stringValue = value as? String else {
            typeMismatch(value, forKey: key, expected: "String")
        }
        return stringValue
    }

    /// Returns the array for the specified key.
    ///
    /// Returns the registered default if the key doesn't exist, otherwise nil.
    public func array(forKey key: String) -> [Any]? {
        guard let value = getValue(forKey: key) else { return nil }
        guard let arrayValue = value as? [Any] else {
            typeMismatch(value, forKey: key, expected: "Array")
        }
        return arrayValue
    }

    /// Returns the dictionary for the specified key.
    ///
    /// Returns the registered default if the key doesn't exist, otherwise nil.
    public func object(forKey key: String) -> [String: Any]? {
        guard let value = getValue(forKey: key) else { return nil }
        guard let objectValue = value as? [String: Any] else {
            typeMismatch(value, forKey: key, expected: "Dictionary")
        }
        return objectValue
    }

    // MARK: - Inspection

    /// Returns a dictionary containing the union of all defaults and explicitly set values.
    ///
    /// Explicitly set values take precedence over registered defaults.
    public func dictionaryRepresentation() -> [String: Any] {
        defaults.merging(values) { _, explicit in explicit }
    }

    // MARK: - Removal

    /// Removes the value for the specified key.
    ///
    /// After removal, get methods will return the registered default if one exists.
    public func removeObject(forKey key: String) {
        values.removeValue(forKey: key)
        saveAsync()
    }

    // MARK: - Saving

    /// Immediately writes the current preferences to disk, synchronously, on the calling thread.
    ///
    /// Preferences are saved automatically with debouncing, so you rarely need this. Call it when
    /// a write must be guaranteed on disk before you return — most importantly from OS lifecycle
    /// callbacks (app backgrounding or termination), where the process can be frozen or killed
    /// before a debounced write lands. Because it does not suspend, it also works on platforms
    /// where async continuations aren't scheduled once the engine stops iterating (on Android
    /// `@MainActor` work runs on the SDL thread, which is no longer pumped at that point).
    ///
    /// Does nothing if no value changed since the last save.
    ///
    /// The engine calls this automatically when the app is backgrounded, terminated, or quit, so
    /// games normally don't need to.
    public func save() {
        cancelPendingSave()
        storage?.write(values, revision: revision)
    }

    // MARK: - Internal Helpers

    func cancelPendingSaveForUnitTests() async {
        cancelPendingSave()
        await storage?.cancelPendingSave()
    }

    // MARK: - Private Helpers

    private func setValue<S: Sendable>(_ value: S, forKey key: String) {
        values[key] = value
        saveAsync()
    }

    private func saveAsync() {
        revision += 1
        cancelPendingSave()
        guard let storage else { return }
        saveTask = Task {
            guard !Task.isCancelled else { return }
            await storage.save(values, revision: revision)
            saveTask = nil
        }
    }

    func cancelPendingSave() {
        saveTask?.cancel()
        saveTask = nil
    }

    private func getValue(forKey key: String) -> Any? {
        // Check cached value first, or defaults.
        return values[key] ?? defaults[key]
    }

    private func typeMismatch(_ value: Any, forKey key: String, expected: String) -> Never {
        fatalError("Preference '\(key)' was read as \(expected), but its value \(value) is of type \(type(of: value))")
    }

    private func jsonSendable(_ value: Any, forKey key: String) -> Sendable {
        do {
            return try toJSONSendable(value)
        } catch {
            fatalError("Preference '\(key)' can't be saved: \(error)")
        }
    }

    private func toJSONSendable(_ value: Any) throws -> Sendable {
        switch value {
        case let bool as Bool:
            return bool
        case let int as Int:
            return int
        case let double as Double where double.isFinite:
            return double
        case let string as String:
            return string
        case let array as [Any]:
            return try array.map { try toJSONSendable($0) }
        case let dictionary as [String: Any]:
            return try dictionary.mapValues { try toJSONSendable($0) }
        default:
            throw PreferencesError(description: "JSON can't store the value \(value) of type \(type(of: value))")
        }
    }
}

private struct PreferencesError: Error, CustomStringConvertible {
    let description: String
}

// MARK: - PersistenceStorage Actor

fileprivate actor FileStorage {
    /// The revision of the values in the file. Locked while writing, as `save()` and the debounced writes can run on
    /// different threads and use the same temporary file.
    private let writtenRevision = Mutex(0)

    private let filePath: String
    private var saveTask: Task<Void, Never>?

    init(filePath: String) {
        self.filePath = filePath
    }

    /// Loads preferences from disk.
    ///
    /// A damaged file must not prevent the game from starting, so the preferences start empty. The next save
    /// replaces the file.
    nonisolated func load() -> [String: Sendable] {
        guard let _ = sdl.getPathInfo(at: filePath) else {
            return [:]
        }

        do {
            let object = try JSONSerialization.jsonObject(with: sdl.loadFile(at: filePath))
            guard object is [String: Any] else {
                throw PreferencesError(description: "The file doesn't contain a dictionary")
            }
            return object as! [String: Sendable]
        } catch {
            logError("Failed to load preferences from \(filePath): \(error)")
            return [:]
        }
    }

    /// Schedules a debounced write, cancelling any previously scheduled one so a burst of changes
    /// collapses into a single disk write.
    func save(_ object: [String: Sendable], revision: Int) async {
        cancelPendingSave()

        saveTask = Task {
            do {
                try await Task.sleep(for: .milliseconds(500))
            } catch {
                // Task was cancelled.
                return
            }

            guard !Task.isCancelled else { return }

            write(object, revision: revision)
            saveTask = nil
        }
    }

    func cancelPendingSave() {
        saveTask?.cancel()
        saveTask = nil
    }

    /// Serializes and writes preferences to disk synchronously.
    ///
    /// `nonisolated` and non-async so it can run on any executor: the actor uses it for its
    /// debounced writes, and ``UserPreferences/save()`` uses it to persist synchronously from a
    /// lifecycle callback without awaiting the actor.
    nonisolated func write(_ object: [String: Sendable], revision: Int) {
        do {
            let data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
            try writtenRevision.withLock { writtenRevision in
                // Nothing changed, or a debounced write that was already on its way is now out of date.
                guard revision > writtenRevision else { return }

                let temporaryPath = filePath + ".tmp"
                try sdl.saveFile(data: data, at: temporaryPath)
                try sdl.renamePath(temporaryPath, to: filePath)
                writtenRevision = revision
            }
        } catch {
            logError("Failed to save preferences to \(filePath): \(error)")
        }
    }
}
