import SDL
import Foundation

/// A drawable node that displays a texture or sprite frame.
open class SpriteNode: Node, @MainActor DrawableNode {
    private var _texture: Texture
    private var _spriteFrame: SpriteFrame?

    public var anchorPoint: Point = Point(x: 0.5, y: 0.5) {
        didSet {
            isRenderGeometryDirty = true
        }
    }

    public var size: Size {
        return _spriteFrame?.originalSize ?? _texture.size
    }

    /// The `Texture` used to draw the sprite.
    public var texture: Texture {
        get {
            return _texture
        }
        set {
            _texture = newValue
            _spriteFrame = nil
            isRenderGeometryDirty = true
        }
    }
    
    /// The `SpriteFrame` used to draw the sprite.
    public var spriteFrame: SpriteFrame? {
        get {
            return _spriteFrame
        }
        set {
            if let newValue {
                _texture = newValue.texture
                _spriteFrame = newValue
                isRenderGeometryDirty = true
            }
        }
    }

    /// The sprite’s color. Defaults to white.
    public var color: Color = .white

    private var sourceRect: SDL_FRect = SDL_FRect()
    private var targetTopLeft: SDL_FPoint = SDL_FPoint()
    private var targetTopRight: SDL_FPoint = SDL_FPoint()
    private var targetBottomLeft: SDL_FPoint = SDL_FPoint()
    private var isRenderGeometryDirty: Bool = true

    /// Initializes a sprite using an existing `Texture`.
    /// - Parameter texture: The texture to initialize with.
    public init(texture: Texture) {
        _texture = texture
        _spriteFrame = nil
    }

    /// Initializes a sprite using an existing `SpriteFrame`.
    /// - Parameter spriteFrame: The `SpriteFrame` to initialize with.
    public init(spriteFrame: SpriteFrame) {
        _texture = spriteFrame.texture
        _spriteFrame = spriteFrame
    }
    
    /// Initializes a sprite by loading a texture from the specified path via the TextureCache.
    /// - Parameter textureAtPath: The path to the texture file.
    /// - Note: This loads the texture through `TextureCache.shared.addTexture(atPath:)`.
    ///   Will crash if the texture cannot be loaded from the specified path.
    public convenience init(textureAtPath path: String) {
        let texture = TextureCache.shared.addTexture(atPath: path)
        self.init(texture: texture)
    }
    
    /// Initializes a sprite using a named sprite frame from the SpriteFrameCache.
    /// - Parameter spriteFrameNamed: The name of the sprite frame in the cache.
    /// - Note: This loads the sprite frame through `SpriteFrameCache.shared.spriteFrame(named:)`.
    ///   Will crash if the cache does not contain a sprite frame with that name.
    public convenience init(spriteFrameNamed name: String) {
        let spriteFrame = SpriteFrameCache.shared.spriteFrame(named: name)!
        self.init(spriteFrame: spriteFrame)
    }

    public func render<R: Renderer>(with renderer: R) {
        if isRenderGeometryDirty {
            let geometry = computeRenderGeometry()
            sourceRect = geometry.sourceRect.sdlRect
            targetTopLeft = geometry.targetQuad.topLeft.sdlPoint
            targetTopRight = geometry.targetQuad.topRight.sdlPoint
            targetBottomLeft = geometry.targetQuad.bottomLeft.sdlPoint
            isRenderGeometryDirty = false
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

    internal func computeRenderGeometry() -> (sourceRect: Rect, targetQuad: Quad) {
        let textureSize = texture.size
        let sourceRect = spriteFrame?.frame ?? Rect(origin: .zero, size: textureSize)
        let sourceSize = sourceRect.size
        let targetSize = spriteFrame?.originalSize ?? textureSize

        // Start with a rect the size of the texture frame, centered at origin.
        let targetRect = Rect(
            origin: Point(x: -sourceSize.width / 2, y: -sourceSize.height / 2),
            size: sourceSize
        )

        // Generate the texture matrix transform.
        let textureTransform = computeTextureTransform(
            sourceSize: sourceSize,
            targetSize: targetSize
        )

        // Apply the texture matrix transform before the world transform.
        let targetQuad = worldTransform * (textureTransform * targetRect)

        return (sourceRect: sourceRect, targetQuad: targetQuad)
    }

    internal func computeTextureTransform(
        sourceSize: Size,
        targetSize: Size
    ) -> Matrix {
        var translation = Point(
            x: (0.5 - anchorPoint.x) * targetSize.width,
            y: (0.5 - anchorPoint.y) * targetSize.height
        )
        var rotation: Double = 0

        if let spriteFrame = self.spriteFrame {
            rotation = spriteFrame.rotated ? Double.pi / 2 : 0
            let rotatedSourceSize = spriteFrame.rotated ? Size(width: sourceSize.height, height: sourceSize.width) : sourceSize
            translation.x += (rotatedSourceSize.width - targetSize.width) / 2 + spriteFrame.offset.x
            translation.y += (rotatedSourceSize.height - targetSize.height) / 2 + spriteFrame.offset.y
        }

        return Matrix(
            translation: translation,
            rotation: rotation,
            scale: .identity
        )
    }

    internal override func setWorldTransformDirty() {
        super.setWorldTransformDirty()
        isRenderGeometryDirty = true
    }
}
