/// Describes how a sprite is positioned within a texture atlas and how it should be rendered.
public struct SpriteFrame {
    /// A rectangle (in pixels) that defines the portion of the texture used to render the sprite.
    public let frame: Rect

    /// The intended rendering size for the sprite (original size before packing).
    public let originalSize: Size

    /// Whether the sprite was rotated 90 degrees when packed into the atlas.
    public let rotated: Bool

    /// The offset of the trimmed sprite content from the top-left corner of the original size.
    public let topLeftTrim: Point

    public init(frame: Rect, originalSize: Size, rotated: Bool, topLeftTrim: Point) {
        self.frame = frame
        self.originalSize = originalSize
        self.rotated = rotated
        self.topLeftTrim = topLeftTrim
    }
}
