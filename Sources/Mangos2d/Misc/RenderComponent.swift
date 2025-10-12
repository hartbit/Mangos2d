import SDL

@MainActor
public final class RenderComponent {
    private var _texture: Texture
    private var _spriteFrame: SpriteFrame?
    private var sourceRect: SDL_FRect = SDL_FRect()
    private var targetTopLeft: SDL_FPoint = SDL_FPoint()
    private var targetTopRight: SDL_FPoint = SDL_FPoint()
    private var targetBottomLeft: SDL_FPoint = SDL_FPoint()
    private var isContentDirty: Bool = true
    private var cachedAnchorPoint: Point?
    private var cachedWorldTransform: Matrix?

    #if DEBUG
    internal var debugId: String?
    #endif
    
    public var texture: Texture {
        get {
            return _texture
        }
        set {
            _texture = newValue
            _spriteFrame = nil
            isContentDirty = true
        }
    }
    
    public var spriteFrame: SpriteFrame? {
        get {
            return _spriteFrame
        }
        set {
            if let newValue = newValue {
                _texture = newValue.texture
                _spriteFrame = newValue
                isContentDirty = true
            }
        }
    }
    
    public var size: Size {
        return _spriteFrame?.originalSize ?? _texture.size
    }
    
    public init(texture: Texture) {
        _texture = texture
        _spriteFrame = nil
        #if DEBUG
        debugId = nil
        #endif
    }

    public init(spriteFrame: SpriteFrame) {
        _texture = spriteFrame.texture
        _spriteFrame = spriteFrame
        #if DEBUG
        debugId = nil
        #endif
    }

    #if DEBUG
    public convenience init(texture: Texture, debugId: String) {
        self.init(texture: texture)
        self.debugId = debugId
    }

    public convenience init(spriteFrame: SpriteFrame, debugId: String) {
        self.init(spriteFrame: spriteFrame)
        self.debugId = debugId
    }
    #endif
    
    internal func render<R: Renderer>(
        with renderer: R,
        anchorPoint: Point,
        worldTransform: Matrix,
        color: Color,
        inheritedAlpha: Double
    ) {
        let needsGeometryUpdate = isContentDirty || 
            cachedAnchorPoint != anchorPoint ||
            cachedWorldTransform != worldTransform
        
        if needsGeometryUpdate {
            let geometry = computeRenderGeometry(
                anchorPoint: anchorPoint,
                worldTransform: worldTransform
            )

            sourceRect = geometry.sourceRect.sdlRect
            targetTopLeft = geometry.targetQuad.topLeft.sdlPoint
            targetTopRight = geometry.targetQuad.topRight.sdlPoint
            targetBottomLeft = geometry.targetQuad.bottomLeft.sdlPoint
            
            isContentDirty = false
            cachedAnchorPoint = anchorPoint
            cachedWorldTransform = worldTransform
        }
        
        let sdlTexture = _texture.sdlTexture(with: renderer)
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
    
    
    private func computeRenderGeometry(
        anchorPoint: Point,
        worldTransform: Matrix
    ) -> (sourceRect: Rect, targetQuad: Quad) {
        let textureSize = _texture.size
        let sourceRect = _spriteFrame?.frame ?? Rect(origin: .zero, size: textureSize)
        let sourceSize = sourceRect.size
        let targetSize = _spriteFrame?.originalSize ?? textureSize
        
        let targetRect = Rect(
            origin: Point(x: -sourceSize.width / 2, y: -sourceSize.height / 2),
            size: sourceSize
        )
        
        let textureTransform = computeTextureTransform(
            sourceSize: sourceSize,
            targetSize: targetSize,
            anchorPoint: anchorPoint
        )
        
        let targetQuad = worldTransform * (textureTransform * targetRect)
        
        return (sourceRect: sourceRect, targetQuad: targetQuad)
    }
    
    private func computeTextureTransform(
        sourceSize: Size,
        targetSize: Size,
        anchorPoint: Point
    ) -> Matrix {
        var translation = Point(
            x: (0.5 - anchorPoint.x) * targetSize.width,
            y: (0.5 - anchorPoint.y) * targetSize.height
        )
        var rotation: Double = 0
        
        if let spriteFrame = _spriteFrame {
            rotation = spriteFrame.rotated ? Double.pi / 2 : 0
            let rotatedSourceSize = spriteFrame.rotated ? 
                Size(width: sourceSize.height, height: sourceSize.width) : sourceSize
            translation.x += (rotatedSourceSize.width - targetSize.width) / 2 + spriteFrame.offset.x
            translation.y += (rotatedSourceSize.height - targetSize.height) / 2 + spriteFrame.offset.y
        }
        
        return Matrix(
            translation: translation,
            rotation: rotation,
            scale: .identity
        )
    }
}
