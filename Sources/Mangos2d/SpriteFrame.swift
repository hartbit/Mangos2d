/// Describes how a sprite is positioned within a texture atlas and how it should be rendered.
@MainActor
public struct SpriteFrame {
    private enum TextureSource {
        case path(String)
        case reference(Texture)
    }

    private let textureSource: TextureSource

    /// The content scale factor for this sprite frame (1 for @1x, 2 for @2x, etc.).
    public let contentScaleFactor: Int

    /// Gets the texture's path, if available.
    public var texturePath: String? {
        switch textureSource {
        case .path(let path):
            return path
        case .reference:
            return nil
        }
    }

    /// Gets the texture for this sprite frame, loading it if necessary.
    ///
    /// Crashes if the texture can't be loaded. Frames are usually added by `SpriteFrameCache`, which already checked
    /// that the image exists.
    public var texture: Texture {
        switch textureSource {
        case .path(let path):
            return try! TextureCache.shared.addTexture(atExactPath: path)
        case .reference(let texture):
            return texture
        }
    }

    /// A rectangle (in pixels) that defines the portion of the texture containing the sprite.
    public let frame: Rect

    /// Whether the sprite was rotated 90 degrees when packed into the sheet.
    public let rotated: Bool

    /// The offset from the top-left corner of the sprite that was trimmed when packed.
    public let offset: Point

    /// The original size of the sprite before packing.
    public let originalSize: Size

    /// Creates a sprite frame with a texture path (for lazy loading).
    /// - Parameters:
    ///     - texturePath: The path to the sprite sheet `Texture` on disk.
    ///     - frame:  A rectangle (in pixels) that defines the portion of the texture containing the sprite.
    ///     - rotated: Whether the sprite was rotated 90 degrees when packed into the sheet.
    ///     - offset: The offset from the top-left corner of the sprite that was trimmed when packed.
    ///     - originalSize: The original size of the sprite before packing.
    ///     - contentScaleFactor: The content scale factor (1 for @1x, 2 for @2x, etc.).
    public init(texturePath: String, frame: Rect, rotated: Bool, offset: Point, originalSize: Size, contentScaleFactor: Int = 1) {
        self.textureSource = .path(texturePath)
        self.frame = frame
        self.rotated = rotated
        self.contentScaleFactor = contentScaleFactor
        self.offset = offset / Double(contentScaleFactor)
        self.originalSize = originalSize / Double(contentScaleFactor)
    }

    /// Creates a sprite frame with a direct texture reference.
    /// - Parameters:
    ///     - texturePath: The path to the sprite sheet `Texture` on disk.
    ///     - frame:  A rectangle (in pixels) that defines the portion of the texture containing the sprite.
    ///     - rotated: Whether the sprite was rotated 90 degrees when packed into the sheet.
    ///     - offset: The offset from the top-left corner of the sprite that was trimmed when packed.
    ///     - originalSize: The original size of the sprite before packing.
    ///     - contentScaleFactor: The content scale factor (1 for @1x, 2 for @2x, etc.).
    public init(texture: Texture, frame: Rect, rotated: Bool, offset: Point, originalSize: Size, contentScaleFactor: Int = 1) {
        self.textureSource = .reference(texture)
        self.frame = frame
        self.rotated = rotated
        self.contentScaleFactor = contentScaleFactor
        self.offset = offset / Double(contentScaleFactor)
        self.originalSize = originalSize / Double(contentScaleFactor)
    }
}
