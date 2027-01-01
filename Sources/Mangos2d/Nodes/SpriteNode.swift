import SDL
import Foundation

/// A drawable node that displays a texture or sprite frame.
open class SpriteNode: Node, @MainActor RenderableNode {
    public var anchorPoint: Point = Point(x: 0.5, y: 0.5) {
        didSet {
            updateOffset(of: renderComponents[0])
        }
    }

    public private(set) var renderComponents: [RenderComponent]

    public var size: Size {
        return renderComponents[0].size
    }

    /// The `Texture` used to draw the sprite.
    public var texture: Texture? {
        get {
            return renderComponents[0].texture
        }
        set {
            if let newValue = newValue {
                renderComponents[0].texture = newValue
                renderQueue?.onRenderComponentsChanged(self)
            }
        }
    }
    
    /// The `SpriteFrame` used to draw the sprite.
    public var spriteFrame: SpriteFrame? {
        get {
            return renderComponents[0].spriteFrame
        }
        set {
            let oldTexture = renderComponents[0].texture
            renderComponents[0].spriteFrame = newValue
            if newValue?.texture !== oldTexture {
                renderQueue?.onRenderComponentsChanged(self)
            }
        }
    }

    /// How many times the texture repeats horizontally and vertically.
    public var textureScale: Scale {
        get { renderComponents[0].textureScale }
        set { renderComponents[0].textureScale = newValue }
    }

    /// The sprite’s color. Defaults to white.
    public var color: Color {
        get { renderComponents[0].color }
        set { renderComponents[0].color = newValue }
    }

    /// Initializes a sprite using an existing `Texture`.
    /// - Parameter texture: The texture to initialize with.
    public init(texture: Texture) {
        let renderComponent = RenderComponent(texture: texture)
        renderComponents = [renderComponent]
        super.init()
        updateOffset(of: renderComponent)
    }

    /// Initializes a sprite using an existing `SpriteFrame`.
    /// - Parameter spriteFrame: The `SpriteFrame` to initialize with.
    public init(spriteFrame: SpriteFrame) {
        let renderComponent = RenderComponent(spriteFrame: spriteFrame)
        renderComponents = [renderComponent]
        super.init()
        updateOffset(of: renderComponent)
    }
    
    /// Initializes a sprite by loading a texture from the specified path via the TextureCache.
    /// - Parameter textureAtPath: The path to the texture file.
    /// - Note: This loads the texture through `TextureCache.shared.addTexture(atPath:)`.
    /// - Throws: An ``AssetError`` if the texture cannot be loaded from the specified path.
    public convenience init(textureAtPath path: String) throws {
        let texture = try TextureCache.shared.addTexture(atPath: path)
        self.init(texture: texture)
    }
    
    /// Initializes a sprite using a named sprite frame from the SpriteFrameCache.
    /// - Parameter spriteFrameNamed: The name of the sprite frame in the cache.
    /// - Note: This loads the sprite frame through `SpriteFrameCache.shared.spriteFrame(named:)`.
    ///   Will crash if the cache does not contain a sprite frame with that name.
    public convenience init(spriteFrameNamed name: String) {
        guard let spriteFrame = SpriteFrameCache.shared.spriteFrame(named: name) else {
            fatalError("There is no sprite frame named '\(name)' in the cache")
        }
        self.init(spriteFrame: spriteFrame)
    }

    private func updateOffset(of renderComponent: RenderComponent) {
        renderComponent.setSizeRelativeOffset(offset: -anchorPoint)
    }
}
