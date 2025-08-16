import SDL
import Foundation

open class SpriteNode: Node, @MainActor DrawableNode {
    /// Defines the point in the sprite that corresponds to the node’s position.
    /// - Note: You specify the value for this property in the unit coordinate space. The default value is (0.5,0.5),
    /// which means that the sprite is centered on its position.
    public var anchorPoint: Point = Point(x: 0.5, y: 0.5) {
        didSet {
            isRenderingGeometryDirty = true
        }
    }

    /// The texture used to draw the sprite.
    public var texture: Texture? {
        didSet {
            isRenderingGeometryDirty = true
        }
    }

    /// The sprite’s color.
    public var color: Color

    /// The dimensions of the sprite, in points.
    public var size: Size {
        didSet {
            isRenderingGeometryDirty = true
        }
    }

    private var sourceRect: SDL_FRect = SDL_FRect()
    private var targetTopLeft: SDL_FPoint = SDL_FPoint()
    private var targetTopRight: SDL_FPoint = SDL_FPoint()
    private var targetBottomLeft: SDL_FPoint = SDL_FPoint()
    private var isRenderingGeometryDirty: Bool = true

    /// Initializes a textured sprite in color using an existing texture object.
    /// - Parameters:
    ///     - texture: A texture to apply to the sprite.
    ///     - color: The color for the new sprite.
    ///     - size: The size for the new sprite.
    public init(texture: Texture?, color: Color, size: Size) {
        self.texture = texture
        self.color = color
        self.size = size
    }

    /// Initializes a textured sprite using an existing texture object.
    /// - Note: The size property of the sprite is set to the dimensions of the texture. The color property is set to
    /// white with an alpha of one (1.0, 1.0, 1.0, 1.0).
    public convenience init(texture: Texture?) {
        let size = texture.map { $0.spriteFrame?.originalSize ?? $0.size() } ?? .zero
        self.init(texture: texture, color: .white, size: size)
    }

    /// Initialized a textured sprite by loading its texture from the texture or texture atlas cache.
    public convenience init(imagePath: String) {
        let cache = TextureCache.shared
        let texture = cache.texture(forKey: imagePath) ?? cache.addTexture(atPath: imagePath)
        self.init(texture: texture)
    }

    public func render<R: Renderer>(with renderer: R) {
        guard let texture else { return }

        if isRenderingGeometryDirty {
            let geometry = texture.computeRenderGeometry(renderingSize: size, anchorPoint: anchorPoint)
            sourceRect = geometry.sourceRect.sdlRect
            let targetQuad = worldTransform * geometry.targetQuad
            targetTopLeft = targetQuad.topLeft.sdlPoint
            targetTopRight = targetQuad.topRight.sdlPoint
            targetBottomLeft = targetQuad.bottomLeft.sdlPoint
            isRenderingGeometryDirty = false
        }

        let sdlTexture = texture.sdlTexture(with: renderer)
        renderer.setTextureColor(sdlTexture, color: color)
        renderer.setTextureAlpha(sdlTexture, alpha: inheritedAlpha)
        renderer.renderTexture(
            sdlTexture,
            sourceRect: &sourceRect,
            targetTopLeft: &targetTopLeft,
            targetTopRight: &targetTopRight,
            targetBottomLeft: &targetBottomLeft
        )
    }

    internal override func setWorldTransformDirty() {
        super.setWorldTransformDirty()
        isRenderingGeometryDirty = true
    }
}
