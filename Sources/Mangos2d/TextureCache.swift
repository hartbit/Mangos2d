/// A thread-safe cache for managing texture resources in the Mangos2d engine.
/// 
/// `TextureCache` provides centralized texture management with automatic memory cleanup
/// through weak references. This prevents texture duplication and manages memory efficiently
/// by allowing textures to be deallocated when no longer referenced elsewhere.
///
/// The cache uses weak references to stored textures, meaning textures will be automatically
/// removed from the cache when they are no longer referenced by other parts of the application.
///
/// ## Usage
/// ```swift
/// // Load and cache a texture
/// let texture = TextureCache.shared.addTexture(atPath: "player.png")
///
/// // Retrieve a cached texture
/// if let cachedTexture = TextureCache.shared.texture(forKey: "player.png") {
///     // Use the cached texture
/// }
/// ```
@MainActor
public final class TextureCache {
    /// The shared singleton instance of the texture cache.
    public static let shared = TextureCache()

    private var textures: [String: Weak<Texture>] = [:]

    private init() {}
}

public extension TextureCache {
    /// Returns the `Texture` containing the image at the path. If a texture already
    /// exists in the cache, it is returned. Otherwise, a new `Texture` is created and
    /// stored in the cache.
    ///
    /// - Parameter path: The file path to the texture resource.
    /// - Returns: The cached or newly created texture.
    /// - Note: If the path does not point to a valid image, this function will not
    /// fail, but will return a `Texture` object which will crash when loaded.
    @discardableResult
    func addTexture(atPath path: String) -> Texture {
        if let texture = texture(forKey: path) {
            return texture
        } else {
            let texture = Texture(path: path)
            textures[path] = Weak(value: texture)
            return texture
        }
    }

    /// Retrieves a cached texture by its key.
    ///
    /// Returns the texture if it exists in the cache and is still alive (not deallocated).
    ///
    /// - Parameter key: The cache key for the desired texture.
    /// - Returns: The cached texture, or `nil` if not found or deallocated.
    func texture(forKey key: String) -> Texture? {
        return textures[key]?.value
    }

    /// Removes a specific texture from the cache.
    ///
    /// This explicitly removes the texture from the cache, regardless of whether
    /// it's still referenced elsewhere.
    ///
    /// - Parameter key: The cache key of the texture to remove.
    func removeTexture(forKey key: String) {
        textures.removeValue(forKey: key)
    }

    /// Removes all textures from the cache.
    ///
    /// This clears the entire cache, removing all texture references.
    func removeAllTextures() {
        textures.removeAll()
    }
}

fileprivate struct Weak<T: AnyObject> {
    weak var value: T?
}
