import SDL
import Foundation

open class SpriteNode: Node, @MainActor DrawableNode {
    /// Defines the point in the sprite that corresponds to the node’s position.
    /// - Note: You specify the value for this property in the unit coordinate space. The default value is (0.5,0.5),
    /// which means that the sprite is centered on its position.
    public var anchorPoint: Point = Point(x: 0.5, y: 0.5)

    private let texture: Texture

    /// The dimensions of the sprite, in points.
    public var size: Size {
        return texture.size()
    }

    public init(texture: Texture) {
        self.texture = texture
    }

    public convenience init(imagePath: String) {
        let cache = TextureCache.shared
        let texture = cache.texture(forKey: imagePath) ?? cache.addTexture(atPath: imagePath)
        self.init(texture: texture)
    }

    public func render<R: Renderer>(with renderer: R) {
        let transform = texture.transform.map { self.worldTransform * $0 } ?? self.worldTransform
        let frame = texture.frame()
        var sourceRect = frame.sdlRect

        let targetRect = Rect(
            x: -anchorPoint.x * frame.width,
            y: -anchorPoint.y * frame.height,
            width: frame.width,
            height: frame.height
        )

        var targetTopLeft = (transform * targetRect.topLeft).sdlPoint
        var targetTopRight = (transform * targetRect.topRight).sdlPoint
        var targetBottomLeft = (transform * targetRect.bottomLeft).sdlPoint

        renderer.setDrawColor(.white)
        renderer.renderTexture(
            texture.texture(with: renderer),
            sourceRect: &sourceRect,
            targetTopLeft: &targetTopLeft,
            targetTopRight: &targetTopRight,
            targetBottomLeft: &targetBottomLeft
        )
    }
}
