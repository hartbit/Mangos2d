public protocol RenderableNode: Node {
    /// The render components that handle the actual rendering.
    var renderComponents: [RenderComponent] { get }

    /// The color to tint the renderable node with.
    var color: Color { get set }

    /// The point, in the renderable region of the node, that corresponds to the node's position.
    /// - Note: You specify the value for this property in the unit coordinate space.
    var anchorPoint: Point { get set }

    /// The dimensions of the renderable node, in points.
    var size: Size { get }
}
