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
/// // Force save (usually not needed)
/// await UserPreferences.standard.synchronize()
/// ```
@MainActor
public final class UserPreferences {
    /// The shared preferences instance.
    public static let standard = UserPreferences()

    private let storage: FileStorage
    private var defaults: [String: Sendable] = [:]
    private var values: [String: Sendable] = [:]
    private var saveTask: Task<Void, Never>?

    internal init() {
        let prefPath = sdl.getPrefPath(org: Director.shared.orgName, app: Director.shared.appName)
        let filePath = prefPath + "preferences.json"
        storage = FileStorage(filePath: filePath)
        values = try! storage.load()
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
        if let value = getValue(forKey: key) {
            guard let boolValue = value as? Bool else {
                preconditionFailure("Value for key '\(key)' is not of type Bool")
            }
            return boolValue
        } else {
            return false
        }
    }

    /// Returns the integer value for the specified key.
    ///
    /// Returns the registered default if the key doesn't exist, otherwise 0.
    public func integer(forKey key: String) -> Int {
        if let value = getValue(forKey: key) {
            guard let intValue = value as? Int else {
                preconditionFailure("Value for key '\(key)' is not of type Int")
            }
            return intValue
        } else {
            return 0
        }
    }

    /// Returns the double value for the specified key.
    ///
    /// Returns the registered default if the key doesn't exist, otherwise 0.0.
    public func double(forKey key: String) -> Double {
        if let value = getValue(forKey: key) {
            guard let doubleValue = value as? Double else {
                preconditionFailure("Value for key '\(key)' is not of type Double")
            }
            return doubleValue
        } else {
            return 0.0
        }
    }

    /// Returns the string value for the specified key.
    ///
    /// Returns the registered default if the key doesn't exist, otherwise nil.
    public func string(forKey key: String) -> String? {
        if let value = getValue(forKey: key) {
            guard let stringValue = value as? String else {
                preconditionFailure("Value for key '\(key)' is not of type String")
            }
            return stringValue
        } else {
            return nil
        }
    }

    /// Returns the array for the specified key.
    ///
    /// Returns the registered default if the key doesn't exist, otherwise nil.
    public func array(forKey key: String) -> [Any]? {
        if let value = getValue(forKey: key) {
            guard let arrayValue = value as? [Any] else {
                preconditionFailure("Value for key '\(key)' is not of type Array")
            }
            return arrayValue
        } else {
            return nil
        }
    }

    /// Returns the dictionary for the specified key.
    ///
    /// Returns the registered default if the key doesn't exist, otherwise nil.
    public func object(forKey key: String) -> [String: Any]? {
        if let value = getValue(forKey: key) {
            guard let objectValue = value as? [String: Any] else {
                preconditionFailure("Value for key '\(key)' is not of type Dictionary")
            }
            return objectValue
        } else {
            return nil
        }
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

    // MARK: - Synchronization

    /// Forces an immediate save of preferences to disk.
    ///
    /// Normally you don't need to call this as preferences are auto-saved with debouncing.
    public func synchronize() async {
        cancelPendingSave()
        await storage.save(values, debounce: nil)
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

// MARK: - PersistenceStorage Actor

fileprivate actor FileStorage {
    private let filePath: String
    private var saveTask: Task<Void, Never>?

    init(filePath: String) {
        self.filePath = filePath
    }

    /// Loads preferences from disk.
    nonisolated func load() throws -> [String: Sendable] {
        guard let _ = sdl.getPathInfo(at: filePath) else {
            return [:]
        }

        let data = sdl.loadFile(at: filePath)
        let object = try JSONSerialization.jsonObject(with: data)
        return object as! [String: Sendable]
    }

    func save(_ object: [String: Sendable], debounce: Duration? = .milliseconds(500)) async {
        cancelPendingSave()

        if let debounce {
            saveTask = Task {
                do {
                    try await Task.sleep(for: debounce)
                } catch {
                    // Task was cancelled.
                    return
                }

                guard !Task.isCancelled else { return }

                await performSave(object)
                saveTask = nil
            }
        } else {
            await performSave(object)
        }
    }

    func cancelPendingSave() {
        saveTask?.cancel()
        saveTask = nil
    }

    private func performSave(_ object: Any) async {
        do {
            let data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
            try sdl.saveFile(data: data, at: filePath)
        } catch {
            logError("Failed to save preferences to \(filePath): \(error)")
        }
    }
}
