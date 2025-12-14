import SDL
import Foundation

open class RectNode: Node, @MainActor RenderableNode {
    public var anchorPoint: Point = Point(x: 0.5, y: 0.5) {
        didSet {
            updateOffset(of: renderComponents[0])
        }
    }

    public private(set) var renderComponents: [RenderComponent]

    public var size: Size {
        get {
            renderComponents[0].size
        }
        set {
            renderComponents[0].size = newValue
            updateOffset(of: renderComponents[0])
        }
    }

    /// The sprite’s color. Defaults to white.
    public var color: Color {
        get { renderComponents[0].color }
        set { renderComponents[0].color = newValue }
    }

    public init(size: Size) {
        let renderComponent = RenderComponent(size: size)
        renderComponents = [renderComponent]
        super.init()
        updateOffset(of: renderComponent)
    }

    private func updateOffset(of renderComponent: RenderComponent) {
        renderComponent.setSizeRelativeOffset(offset: -anchorPoint)
    }
}
