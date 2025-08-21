import SDL
import Foundation

open class SpriteNode: Node, @MainActor DrawableNode {
    private enum Store {
        case texture(Texture)
        case spriteFrame(SpriteFrame)
    }

    private var underlyingTexture: Texture

    /// Defines the point in the sprite that corresponds to the node’s position.
    /// - Note: You specify the value for this property in the unit coordinate space. The default value is (0.5,0.5),
    /// which means that the sprite is centered on its position.
    public var anchorPoint: Point = Point(x: 0.5, y: 0.5) {
        didSet {
            isRenderGeometryDirty = true
        }
    }

    public var size: Size {
        switch store {
        case .texture(let texture):
            return texture.size()
        case .spriteFrame(let spriteFrame):
            return spriteFrame.originalSize
        }
    }

    /// The texture used to draw the sprite.
    public var texture: Texture? {
        get {
            switch store {
            case .texture(let texture):
                return texture
            default:
                return nil
            }
        }
        set {
            if let newValue {
                store = .texture(newValue)
                underlyingTexture = newValue
                isRenderGeometryDirty = true
            }
        }
    }
    
    /// The sprite frame used to draw the sprite (if using sprite frames).
    public var spriteFrame: SpriteFrame? {
        get {
            switch store {
            case .spriteFrame(let spriteFrame):
                return spriteFrame
            default:
                return nil
            }
        }
        set {
            if let newValue {
                store = .spriteFrame(newValue)
                underlyingTexture = newValue.texture
                isRenderGeometryDirty = true
            }
        }
    }

    /// The sprite’s color. Defaults to white.
    public var color: Color = .white

    private var store: Store
    private var sourceRect: SDL_FRect = SDL_FRect()
    private var targetTopLeft: SDL_FPoint = SDL_FPoint()
    private var targetTopRight: SDL_FPoint = SDL_FPoint()
    private var targetBottomLeft: SDL_FPoint = SDL_FPoint()
    private var isRenderGeometryDirty: Bool = true

    /// Initializes a sprite using an existing `Texture`.
    /// - Parameter texture: The texture to initialize with.
    public init(texture: Texture) {
        store = .texture(texture)
        underlyingTexture = texture
    }

    /// Initializes a sprite using an existing `SpriteFrame`.
    /// - Parameter spriteFrame: The `SpriteFrame` to initialize with.
    public init(spriteFrame: SpriteFrame) {
        store = .spriteFrame(spriteFrame)
        underlyingTexture = spriteFrame.texture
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

        let sdlTexture = underlyingTexture.sdlTexture(with: renderer)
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

    func computeRenderGeometry() -> (sourceRect: Rect, targetQuad: Quad) {
        let sourceSize: Size
        let targetSize: Size
        let sourceRect: Rect
        switch store {
        case .texture(let texture):
            let textureSize = texture.size()
            sourceSize = textureSize
            targetSize = textureSize
            sourceRect = Rect(origin: .zero, size: textureSize)
        case .spriteFrame(let spriteFrame):
            sourceSize = spriteFrame.frame.size
            targetSize = spriteFrame.originalSize
            sourceRect = spriteFrame.frame
        }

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

    func computeTextureTransform(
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
