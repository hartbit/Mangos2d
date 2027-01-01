/// The error thrown when a file of the game, such as an image or a font, is missing or invalid.
public struct AssetError: Error, CustomStringConvertible {
    /// The path of the file.
    public let path: String

    /// What is wrong with the file.
    public let reason: String

    public var description: String { "\(path): \(reason)" }
}

/// Runs code that loads a file, and adds the file's path to the errors that it throws.
internal func loadingAsset<T>(at path: String, _ load: () throws -> T) throws -> T {
    do {
        return try load()
    } catch let error as AssetError {
        throw error
    } catch {
        throw AssetError(path: path, reason: "\(error)")
    }
}
