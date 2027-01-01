/// A thread-safe cache for managing TTF font resources in the Mangos2d engine.
///
/// `TTFFontCache` provides centralized font management with automatic memory cleanup
/// through weak references. This prevents font duplication and manages memory efficiently
/// by allowing fonts to be deallocated when no longer referenced elsewhere.
///
/// The cache uses weak references to stored fonts, meaning fonts will be automatically
/// removed from the cache when they are no longer referenced by other parts of the application.
///
/// ## Usage
/// ```swift
/// // Load and cache a font
/// let font = try TTFFontCache.shared.addFont(atPath: "arial.ttf")
///
/// // Retrieve a cached font
/// if let cachedFont = TTFFontCache.shared.font(forKey: "arial.ttf") {
///     // Use the cached font
/// }
/// ```
@MainActor
public final class TTFFontCache {
    /// The shared singleton instance of the font cache.
    public static let shared = TTFFontCache()

    private var fonts: [String: Weak<TTFFont>] = [:]

    private init() {}

    /// Returns the `TTFFont` containing the font at the path. If a font already
    /// exists in the cache, it is returned. Otherwise, a new `TTFont` is loaded and
    /// stored in the cache.
    ///
    /// - Parameter path: The file path to the font resource.
    /// - Returns: The cached or newly created font.
    /// - Throws: An ``AssetError`` if the path does not point to a valid font.
    @discardableResult
    public func addFont(atPath path: String) throws -> TTFFont {
        if let font = font(forKey: path) {
            return font
        } else {
            let sdlFont = try loadingAsset(at: path) { try sdl.openFont(at: path) }
            let font = TTFFont(sdlFont: sdlFont, originalFont: nil)
            fonts[path] = Weak(value: font)
            return font.copy()
        }
    }

    /// Retrieves a cached font by its key.
    ///
    /// Returns the font if it exists in the cache and is still alive (not deallocated).
    ///
    /// - Parameter key: The cache key for the desired font.
    /// - Returns: The cached font, or `nil` if not found or deallocated.
    public func font(forKey key: String) -> TTFFont? {
        return fonts[key]?.value?.copy()
    }

    /// Removes a specific font from the cache.
    ///
    /// This explicitly removes the font from the cache, regardless of whether
    /// it's still referenced elsewhere.
    ///
    /// - Parameter key: The cache key of the font to remove.
    public func removeFont(forKey key: String) {
        fonts.removeValue(forKey: key)
    }

    /// Removes all fonts from the cache.
    ///
    /// This clears the entire cache, removing all font references.
    public func removeAllFonts() {
        fonts.removeAll()
    }
}
