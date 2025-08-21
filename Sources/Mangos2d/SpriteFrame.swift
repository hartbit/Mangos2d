/// Describes how a sprite is positioned within a texture atlas and how it should be rendered.
@MainActor
public struct SpriteFrame {
    private enum TextureSource {
        case path(String)
        case reference(Texture)
    }

    /// Returns the `SpriteFrame` from its name from the `SpriteFrameCache`.
    /// - Note: Will crash if the cache did not contain a `SpriteFrame` with that name.
    public static func named(_ name: String) -> SpriteFrame {
        if let spriteFrame = SpriteFrameCache.shared.spriteFrame(named: name) {
            return spriteFrame
        } else {
            preconditionFailure("No SpriteFrame named \(name)")
        }
    }

    private let textureSource: TextureSource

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
    public var texture: Texture {
        switch textureSource {
        case .path(let path):
            return TextureCache.shared.addTexture(atPath: path)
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
    public init(texturePath: String, frame: Rect, rotated: Bool, offset: Point, originalSize: Size) {
        self.textureSource = .path(texturePath)
        self.frame = frame
        self.rotated = rotated
        self.offset = offset
        self.originalSize = originalSize
    }
    
    /// Creates a sprite frame with a direct texture reference.
    /// - Parameters:
    ///     - texturePath: The path to the sprite sheet `Texture` on disk.
    ///     - frame:  A rectangle (in pixels) that defines the portion of the texture containing the sprite.
    ///     - rotated: Whether the sprite was rotated 90 degrees when packed into the sheet.
    ///     - offset: The offset from the top-left corner of the sprite that was trimmed when packed.
    ///     - originalSize: The original size of the sprite before packing.
    public init(texture: Texture, frame: Rect, rotated: Bool, offset: Point, originalSize: Size) {
        self.textureSource = .reference(texture)
        self.frame = frame
        self.rotated = rotated
        self.offset = offset
        self.originalSize = originalSize
    }
}
