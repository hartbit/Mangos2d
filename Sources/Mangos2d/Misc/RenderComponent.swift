import SDL

@MainActor
public final class RenderComponent {
    private var _texture: Texture? = nil
    private var _spriteFrame: SpriteFrame? = nil
    private var _size: Size = .zero
    private var targetQuad: Quad = .zero

    /// Stored inline to avoid a heap allocation per component. A homogeneous tuple is laid out
    /// contiguously, like a C array. `InlineArray` would be clearer, but it requires iOS 26.
    private var vertices = (
        topLeft: SDL_Vertex(),
        topRight: SDL_Vertex(),
        bottomRight: SDL_Vertex(),
        bottomLeft: SDL_Vertex()
    )

    private var cachedWorldTransform: Matrix?

    /// The display scale that ``cachedWorldTransform`` was computed with. Read live from the
    /// `Director` each render and compared here, so a display-scale change (rotation, foldable
    /// open/close, moving to a display with a different density) forces a recompute even when the
    /// node's own world transform is unchanged. `.nan` forces the first render to recompute.
    private var cachedDisplayScale: Double = .nan

    #if DEBUG
    internal var debugId: String?
    #endif

    public var texture: Texture? {
        get {
            return _texture
        }
        set {
            if let newValue {
                _texture = newValue
                _spriteFrame = nil
                _size = newValue.size / Double(newValue.contentScaleFactor)
                updateTargetQuad()
                updateTextureCoordinates()
            }
        }
    }

    public var spriteFrame: SpriteFrame? {
        get {
            return _spriteFrame
        }
        set {
            if let newValue {
                _texture = newValue.texture
                _spriteFrame = newValue
                _size = newValue.originalSize
                updateTargetQuad()
                updateTextureCoordinates()
            }
        }
    }

    public var offset: Point = .zero {
        didSet {
            if offset != oldValue {
                updateTargetQuad()
            }
        }
    }

    public var size: Size {
        get {
            return _size
        }
        set {
            _texture = nil
            _spriteFrame = nil
            _size = newValue
            updateTargetQuad()
        }
    }

    public var textureScale: Scale = .identity {
        didSet {
            if textureScale != oldValue {
                updateTextureCoordinates()
            }
        }
    }

    public var color: Color = .white {
        didSet {
            updateColors()
        }
    }

    public init(texture: Texture) {
        self.texture = texture
        updateColors()
        #if DEBUG
        debugId = nil
        #endif
    }

    public init(spriteFrame: SpriteFrame) {
        self.spriteFrame = spriteFrame
        updateColors()
        #if DEBUG
        debugId = nil
        #endif
    }

    public init(size: Size) {
        self.size = size
        updateColors()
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

    public func setSizeRelativeOffset(offset: Point) {
        let size = self.size
        self.offset = Point(x: size.width * offset.x, y: size.height * offset.y)
    }

    internal func render<R: Renderer>(
        with renderer: R,
        worldTransform: Matrix,
        inheritedAlpha: Double
    ) {
        let displayScale = Director.shared.displayScale
        if cachedWorldTransform != worldTransform || cachedDisplayScale != displayScale {
            updatePositions(worldTransform: worldTransform, displayScale: displayScale)
            cachedWorldTransform = worldTransform
            cachedDisplayScale = displayScale
        }

        updateAlpha(inheritedAlpha: inheritedAlpha)

        let sdlTexture = texture?.sdlTexture(with: renderer)
        // Without a texture, SDL would draw a solid rectangle.
        if texture != nil && sdlTexture == nil { return }

        if sdlTexture == nil {
            renderer.setDrawBlendMode(SDL_BLENDMODE_BLEND)
        }

        withUnsafeBytes(of: vertices) { vertices in
            withUnsafeBytes(of: indices) { indices in
                renderer.renderGeometry(
                    texture: sdlTexture,
                    vertices: vertices.assumingMemoryBound(to: SDL_Vertex.self),
                    indices: indices.assumingMemoryBound(to: Int32.self)
                )
            }
        }

        if sdlTexture == nil {
            renderer.setDrawBlendMode(SDL_BLENDMODE_NONE)
        }
    }

    private func updateTargetQuad() {
        if let texture = _texture {
            let scaleFactor = _spriteFrame?.contentScaleFactor ?? texture.contentScaleFactor
            let sourceSize = (_spriteFrame?.frame.size ?? texture.size) / Double(scaleFactor)
            let targetRect = Rect(
                origin: Point(x: -sourceSize.width / 2, y: -sourceSize.height / 2),
                size: sourceSize
            )
            let textureTransform = computeTextureTransform(sourceSize: sourceSize)
            targetQuad = textureTransform * targetRect
        } else {
            targetQuad = Rect(
                x: offset.x,
                y: offset.y,
                width: size.width,
                height: size.height,
            ).quad
        }

        // Force positions update on next render call.
        cachedWorldTransform = nil
    }

    private func computeTextureTransform(sourceSize: Size) -> Matrix {
        var translation = Point(
            x: offset.x + size.width / 2,
            y: offset.y + size.height / 2
        )
        var rotation: Double = 0

        if let spriteFrame = _spriteFrame {
            rotation = spriteFrame.rotated ? Double.pi / 2 : 0
            let rotatedSourceSize = spriteFrame.rotated ?
                Size(width: sourceSize.height, height: sourceSize.width) : sourceSize
            translation.x += (rotatedSourceSize.width - size.width) / 2 + spriteFrame.offset.x
            translation.y += (rotatedSourceSize.height - size.height) / 2 + spriteFrame.offset.y
        }

        return Matrix(
            translation: translation,
            rotation: rotation,
            scale: .identity
        )
    }

    private func updatePositions(worldTransform: Matrix, displayScale: Double) {
        let displayTransform = Matrix(
            translation: .zero,
            rotation: 0,
            scale: Scale(x: displayScale, y: displayScale)
        )
        let worldQuad = displayTransform * worldTransform * targetQuad
        vertices.topLeft.position = worldQuad.topLeft.sdlPoint
        vertices.topRight.position = worldQuad.topRight.sdlPoint
        vertices.bottomRight.position = worldQuad.bottomRight.sdlPoint
        vertices.bottomLeft.position = worldQuad.bottomLeft.sdlPoint
    }

    private func updateColors() {
        let sdlColor = color.sdlFColor
        vertices.topLeft.color = sdlColor
        vertices.topRight.color = sdlColor
        vertices.bottomRight.color = sdlColor
        vertices.bottomLeft.color = sdlColor
    }

    private func updateAlpha(inheritedAlpha: Double) {
        let alpha = Float(color.alpha * inheritedAlpha)
        vertices.topLeft.color.a = alpha
        vertices.topRight.color.a = alpha
        vertices.bottomRight.color.a = alpha
        vertices.bottomLeft.color.a = alpha
    }

    private func updateTextureCoordinates() {
        guard let texture = _texture else { return }
        let sourceRect = _spriteFrame?.frame ?? Rect(origin: .zero, size: texture.size)

        let left = sourceRect.x / texture.size.width
        let right = (sourceRect.x + sourceRect.width) / texture.size.width
        let top = sourceRect.y / texture.size.height
        let bottom = (sourceRect.y + sourceRect.height) / texture.size.height

        let leftF = Float(left)
        let topF = Float(top)
        let tiledRightF = Float(left + (right - left) * textureScale.x)
        let tiledBottomF = Float(top + (bottom - top) * textureScale.y)

        vertices.topLeft.tex_coord = SDL_FPoint(x: leftF, y: topF)
        vertices.topRight.tex_coord = SDL_FPoint(x: tiledRightF, y: topF)
        vertices.bottomRight.tex_coord = SDL_FPoint(x: tiledRightF, y: tiledBottomF)
        vertices.bottomLeft.tex_coord = SDL_FPoint(x: leftF, y: tiledBottomF)
    }
}

/// The two triangles of the quad, as indices into `RenderComponent.vertices`.
private let indices: (Int32, Int32, Int32, Int32, Int32, Int32) = (0, 1, 2, 0, 2, 3)
