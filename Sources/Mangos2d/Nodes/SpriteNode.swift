import SDL
import Foundation

/// A drawable node that displays a texture or sprite frame.
open class SpriteNode: Node, @MainActor DrawableNode {
    private var renderComponent: TextureRenderComponent

    public var anchorPoint: Point = Point(x: 0.5, y: 0.5) {
        didSet {
            if anchorPoint != oldValue {
                renderComponent.setGeometryDirty()
            }
        }
    }

    public var size: Size {
        return renderComponent.size
    }

    /// The `Texture` used to draw the sprite.
    public var texture: Texture? {
        get {
            return renderComponent.texture
        }
        set {
            if let newValue = newValue {
                renderComponent.texture = newValue
            }
        }
    }
    
    /// The `SpriteFrame` used to draw the sprite.
    public var spriteFrame: SpriteFrame? {
        get {
            return renderComponent.spriteFrame
        }
        set {
            renderComponent.spriteFrame = newValue
        }
    }

    /// The sprite’s color. Defaults to white.
    public var color: Color = .white

    /// Initializes a sprite using an existing `Texture`.
    /// - Parameter texture: The texture to initialize with.
    public init(texture: Texture) {
        renderComponent = TextureRenderComponent(texture: texture)
    }

    /// Initializes a sprite using an existing `SpriteFrame`.
    /// - Parameter spriteFrame: The `SpriteFrame` to initialize with.
    public init(spriteFrame: SpriteFrame) {
        renderComponent = TextureRenderComponent(spriteFrame: spriteFrame)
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
        renderComponent.render(
            with: renderer,
            color: color,
            inheritedAlpha: inheritedAlpha,
            anchorPoint: anchorPoint,
            worldTransform: worldTransform
        )
    }

    internal override func setWorldTransformDirty() {
        super.setWorldTransformDirty()
        renderComponent.setGeometryDirty()
    }
}
