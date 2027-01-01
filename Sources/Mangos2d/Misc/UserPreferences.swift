import Foundation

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

    private let storage: FileStorage
    private let filePath: String
    private var defaults: [String: Sendable] = [:]
    private var values: [String: Sendable] = [:]
    private var saveTask: Task<Void, Never>?

    internal convenience init() {
        let prefPath = sdl.getPrefPath(org: Director.shared.orgName, app: Director.shared.appName)
        self.init(filePath: prefPath + "preferences.json")
    }

    internal init(filePath: String) {
        self.filePath = filePath
        storage = FileStorage(filePath: filePath)
        values = storage.load()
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
            guard let sendable = try? toJSONSendable(value) else {
                preconditionFailure("Default value for key '\(key)' is not JSON compatible")
            }
            self.defaults[key] = sendable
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
    public func set(_ value: Double, forKey key: String) {
        setValue(value, forKey: key)
    }

    /// Sets a string value for the specified key.
    public func set(_ value: String, forKey key: String) {
        setValue(value, forKey: key)
    }

    /// Sets an array for the specified key.
    public func set(_ value: [Any], forKey key: String) {
        guard let sendable = try? value.map({ try toJSONSendable($0) }) else {
            preconditionFailure("Array values for key '\(key)' are not JSON compatible")
        }
        setValue(sendable, forKey: key)
    }

    /// Sets a dictionary for the specified key.
    public func set(_ value: [String: Any], forKey key: String) {
        guard let sendable = try? value.mapValues({ try toJSONSendable($0) }) else {
            preconditionFailure("Dictionary values for key '\(key)' are not JSON compatible")
        }
        setValue(sendable, forKey: key)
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
    /// The engine calls this automatically when the app is backgrounded, terminated, or quit, so
    /// games normally don't need to.
    public func save() {
        cancelPendingSave()
        FileStorage.write(values, to: filePath)
    }

    // MARK: - Internal Helpers

    func cancelPendingSaveForUnitTests() async {
        cancelPendingSave()
        await storage.cancelPendingSave()
    }

    // MARK: - Private Helpers

    private func setValue<S: Sendable>(_ value: S, forKey key: String) {
        values[key] = value
        saveAsync()
    }

    private func saveAsync() {
        cancelPendingSave()
        saveTask = Task { [storage] in
            guard !Task.isCancelled else { return }
            await storage.save(values)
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

    private func toJSONSendable(_ value: Any) throws -> Sendable {
        switch value {
        case let bool as Bool:
            return bool
        case let int as Int:
            return int
        case let double as Double:
            return double
        case let string as String:
            return string
        case let array as [Any]:
            return try array.map { try toJSONSendable($0) }
        case let dictionary as [String: Any]:
            return try dictionary.mapValues { try toJSONSendable($0) }
        default:
            throw NotJSONError()
        }
    }
}

struct NotJSONError: Error {}

private struct PreferencesError: Error, CustomStringConvertible {
    let description: String
}

// MARK: - PersistenceStorage Actor

fileprivate actor FileStorage {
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
    func save(_ object: [String: Sendable]) async {
        cancelPendingSave()

        saveTask = Task {
            do {
                try await Task.sleep(for: .milliseconds(500))
            } catch {
                // Task was cancelled.
                return
            }

            guard !Task.isCancelled else { return }

            Self.write(object, to: filePath)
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
    nonisolated static func write(_ object: [String: Sendable], to filePath: String) {
        do {
            let data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
            let temporaryPath = filePath + ".tmp"
            try sdl.saveFile(data: data, at: temporaryPath)
            try sdl.renamePath(temporaryPath, to: filePath)
        } catch {
            logError("Failed to save preferences to \(filePath): \(error)")
        }
    }
}
