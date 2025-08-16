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
///
/// // Add a texture with a custom key
/// TextureCache.shared.addTexture(myTexture, forKey: "custom_key")
///
/// // Add all frames from a texture atlas
/// let atlas = TextureCache.shared.addTexturesFromAtlas(atPath: "sprites.json", withKeyPrefix: "player")
/// // Now you can create sprites using atlas frame names:
/// let sprite = SpriteNode(imagePath: "player.idle")
///
/// // Remove all atlas textures when done
/// TextureCache.shared.removeTexturesFromAtlas(atlas, withKeyPrefix: "player")
/// ```
@MainActor
public final class TextureCache {
    /// The shared singleton instance of the texture cache.
    public static let shared = TextureCache()

    private var textures: [String: Weak<Texture>] = [:]

    private init() {}
}

public extension TextureCache {
    /// Adds an existing texture to the cache with the specified key.
    ///
    /// The texture is stored using a weak reference, allowing it to be automatically
    /// removed from the cache when no longer referenced elsewhere.
    ///
    /// - Parameters:
    ///   - texture: The texture to cache
    ///   - key: The unique identifier for the cached texture
    func addTexture(_ texture: Texture, forKey key: String) {
        textures[key] = Weak(value: texture)
    }

    /// Creates a new texture from a file path and adds it to the cache.
    ///
    /// This is a convenience method that creates a texture from the specified path
    /// and immediately caches it. If no custom key is provided, the file path
    /// is used as the cache key.
    ///
    /// - Parameters:
    ///   - path: The file path to the texture resource
    ///   - key: Optional custom cache key. If nil, the path is used as the key
    /// - Returns: The newly created and cached texture
    @discardableResult
    func addTexture(atPath path: String, forKey key: String? = nil) -> Texture {
        let cacheKey = key ?? path
        let texture = Texture(path: path)
        addTexture(texture, forKey: cacheKey)
        return texture
    }

    /// Retrieves a cached texture by its key.
    ///
    /// Returns the texture if it exists in the cache and is still alive (not deallocated).
    /// If the texture has been deallocated, this method returns nil and the cache
    /// entry is effectively cleaned up automatically due to the weak reference.
    ///
    /// - Parameter key: The cache key for the desired texture
    /// - Returns: The cached texture, or nil if not found or deallocated
    func texture(forKey key: String) -> Texture? {
        return textures[key]?.value
    }

    /// Removes a specific texture from the cache.
    ///
    /// This explicitly removes the texture from the cache, regardless of whether
    /// it's still referenced elsewhere. The texture itself is not deallocated
    /// unless this was the last reference to it.
    ///
    /// - Parameter key: The cache key of the texture to remove
    func removeTexture(forKey key: String) {
        textures.removeValue(forKey: key)
    }

    /// Removes all textures from the cache.
    ///
    /// This clears the entire cache, removing all texture references. Individual
    /// textures will only be deallocated if they are not referenced elsewhere
    /// in the application.
    func removeAllTextures() {
        textures.removeAll()
    }

    /// Adds all textures from a sprite sheet to the cache.
    ///
    /// Each frame from the sprite sheet is registered in the cache using its frame name as the key.
    /// If a prefix is provided, the key format will be "prefix.frameName", otherwise
    /// just "frameName" is used. This allows multiple sprite sheets to coexist without
    /// naming conflicts.
    ///
    /// - Parameters:
    ///   - spriteSheet: The sprite sheet containing frames to add
    ///   - prefix: Optional prefix to prepend to frame names to prevent collisions
    func addTexturesFromSpriteSheet(_ spriteSheet: SpriteSheet, withKeyPrefix prefix: String? = nil) {
        for frameName in spriteSheet.textureNames {
            let cacheKey = prefix.map { "\($0).\(frameName)" } ?? frameName
            let texture = spriteSheet.textureNamed(frameName)
            addTexture(texture, forKey: cacheKey)
        }
    }

    /// Creates a sprite sheet from a file path and adds all its textures to the cache.
    ///
    /// This is a convenience method that loads a sprite sheet from the specified path
    /// and immediately adds all its frames to the cache using the frame names as keys.
    /// If a prefix is provided, it will be prepended to all frame names.
    ///
    /// - Parameters:
    ///   - path: The file path to the sprite sheet definition
    ///   - prefix: Optional prefix to prepend to frame names to prevent collisions
    /// - Returns: The newly created sprite sheet
    @discardableResult
    func addTexturesFromSpriteSheet(atPath path: String, withKeyPrefix prefix: String? = nil) -> SpriteSheet {
        let spriteSheet = SpriteSheet(path: path)
        addTexturesFromSpriteSheet(spriteSheet, withKeyPrefix: prefix)
        return spriteSheet
    }

    /// Removes all textures from a sprite sheet from the cache.
    ///
    /// This method removes all frame textures that were previously added from the specified
    /// sprite sheet using the same key prefix. If no prefix was used when adding the sprite sheet,
    /// pass nil for the prefix parameter.
    ///
    /// - Parameters:
    ///   - spriteSheet: The sprite sheet whose frames should be removed from the cache
    ///   - prefix: The same prefix that was used when adding the sprite sheet textures, or nil if no prefix was used
    func removeTexturesFromSpriteSheet(_ spriteSheet: SpriteSheet, withKeyPrefix prefix: String? = nil) {
        for frameName in spriteSheet.textureNames {
            let cacheKey = prefix.map { "\($0).\(frameName)" } ?? frameName
            removeTexture(forKey: cacheKey)
        }
    }
}

fileprivate struct Weak<T: AnyObject> {
    weak var value: T?
}
