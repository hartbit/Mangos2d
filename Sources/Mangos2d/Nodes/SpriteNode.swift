import SDL
import Foundation

open class SpriteNode: Node, @MainActor DrawableNode {
    /// Defines the point in the sprite that corresponds to the node’s position.
    /// - Note: You specify the value for this property in the unit coordinate space. The default value is (0.5,0.5),
    /// which means that the sprite is centered on its position.
    public var anchorPoint: Point = Point(x: 0.5, y: 0.5) {
        didSet {
            areRectsDirty = true
        }
    }

    /// The texture used to draw the sprite.
    public var texture: Texture? {
        didSet {
            areRectsDirty = true
        }
    }

    /// The sprite’s color.
    public var color: Color

    /// The dimensions of the sprite, in points.
    public var size: Size {
        didSet {
            areRectsDirty = true
        }
    }

    private var sourceRect: SDL_FRect = SDL_FRect()
    private var targetRectTopLeft: SDL_FPoint = SDL_FPoint()
    private var targetRectTopRight: SDL_FPoint = SDL_FPoint()
    private var targetRectBottomLeft: SDL_FPoint = SDL_FPoint()
    private var areRectsDirty: Bool = true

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
        let size = texture.map { $0.targetSize ?? $0.frame?.size ?? $0.size() } ?? .zero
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

        if areRectsDirty {
            let textureSize = texture.size()
            sourceRect = texture.frame?.sdlRect ?? SDL_FRect(x: 0, y: 0, w: Float(textureSize.width), h: Float(textureSize.height))

            // Start with a center-origin rectangle for texture transformations.
            let centerRect = Rect(
                x: -(texture.frame?.width ?? textureSize.width) / 2,
                y: -(texture.frame?.height ?? textureSize.height) / 2,
                width: texture.frame?.width ?? textureSize.width,
                height: texture.frame?.height ?? textureSize.height
            )
            var targetTopLeft = centerRect.topLeft
            var targetTopRight = centerRect.topRight
            var targetBottomLeft = centerRect.bottomLeft
            
            // Apply texture transform first (if any).
            if let textureTransform = texture.getTransform(size: size) {
                targetTopLeft = textureTransform * targetTopLeft
                targetTopRight = textureTransform * targetTopRight
                targetBottomLeft = textureTransform * targetBottomLeft
            }
            
            // Offset based on anchorPoint.
            let anchorOffset = Point(x: (0.5 - anchorPoint.x) * size.width, y: (0.5 - anchorPoint.y) * size.height)
            targetTopLeft += anchorOffset
            targetTopRight += anchorOffset
            targetBottomLeft += anchorOffset
            
            // Then apply world transformation.
            targetRectTopLeft = (worldTransform * targetTopLeft).sdlPoint
            targetRectTopRight = (worldTransform * targetTopRight).sdlPoint
            targetRectBottomLeft = (worldTransform * targetBottomLeft).sdlPoint

            areRectsDirty = false
        }

        let sdlTexture = texture.sdlTexture(with: renderer)
        renderer.setTextureColor(sdlTexture, color: color)
        renderer.setTextureAlpha(sdlTexture, alpha: inheritedAlpha)
        renderer.renderTexture(
            sdlTexture,
            sourceRect: &sourceRect,
            targetTopLeft: &targetRectTopLeft,
            targetTopRight: &targetRectTopRight,
            targetBottomLeft: &targetRectBottomLeft
        )
    }

    internal override func setWorldTransformDirty() {
        super.setWorldTransformDirty()
        areRectsDirty = true
    }
}
