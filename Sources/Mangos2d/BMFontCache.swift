/// A main-actor cache for managing BMFont resources in the Mangos2d engine.
///
/// `BMFontCache` provides centralized BMFont management with strong references
/// to keep font data alive. This enables reliable preloading and management
/// of bitmap fonts without requiring immediate usage.
///
/// The cache uses strong references to stored fonts, meaning BMFonts will
/// remain available until explicitly removed from the cache.
///
/// ## Usage
/// ```swift
/// // Load and cache a bitmap font
/// let font = BMFontCache.shared.addFont(atPath: "arial.fnt")
///
/// // Retrieve a cached bitmap font
/// if let cachedFont = BMFontCache.shared.font(forKey: "arial.fnt") {
///     // Use the cached font
/// }
///
/// // Add a font with a custom key
/// BMFontCache.shared.addFont(myFont, forKey: "custom_key")
///
/// // Remove fonts when done
/// BMFontCache.shared.removeFont(forKey: "arial.fnt")
/// ```
@MainActor
public final class BMFontCache {
    /// The shared singleton instance of the BMFont cache.
    public static let shared = BMFontCache()

    private var bmFonts: [String: BMFont] = [:]

    private init() {}

    /// Returns the `BMFont` containing the font data at the path. If a font already
    /// exists in the cache, it is returned. Otherwise, a new `BMFont` is loaded and
    /// stored in the cache.
    ///
    /// - Parameter path: The file path to the BMFont resource.
    /// - Returns: The cached or newly created BMFont.
    /// - Note: If the path does not point to a valid BMFont file, this function will crash.
    @discardableResult
    public func addFont(atPath path: String) -> BMFont {
        if let font = font(forKey: path) {
            return font
        } else {
            let font = parseFont(atPath: path)
            bmFonts[path] = font
            return font
        }
    }

    /// Adds an existing `BMFont` to the cache with the specified key. If a font is already cached
    /// with the key, it will be replaced.
    ///
    /// - Parameters:
    ///   - font: The BMFont to cache.
    ///   - key: The unique identifier for the cached BMFont.
    public func addFont(_ font: BMFont, forKey key: String) {
        bmFonts[key] = font
    }

    /// Retrieves a cached BMFont by its key.
    ///
    /// Returns the BMFont if it exists in the cache.
    ///
    /// - Parameter key: The cache key for the desired BMFont.
    /// - Returns: The cached BMFont, or `nil` if not found.
    public func font(forKey key: String) -> BMFont? {
        return bmFonts[key]
    }

    /// Removes a specific BMFont from the cache.
    ///
    /// This explicitly removes the BMFont from the cache.
    ///
    /// - Parameter key: The cache key of the BMFont to remove.
    /// - Returns: The BMFont that was removed, or `nil` if the key was not present in the cache.
    @discardableResult
    public func removeFont(forKey key: String) -> BMFont? {
        return bmFonts.removeValue(forKey: key)
    }

    /// Removes all BMFonts from the cache.
    ///
    /// This clears the entire cache, removing all BMFont references.
    public func removeAllFonts() {
        bmFonts.removeAll()
    }

    private func parseFont(atPath path: String) -> BMFont {
        let data = sdl.loadFile(at: path)
        guard let text = String(data: data, encoding: .utf8) else {
            preconditionFailure("Invalid bmfont contents")
        }
        return try! BMFont(text: text)
    }
}
