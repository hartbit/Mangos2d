public protocol DrawableNode: Node {
    /// The texture used to render the node.
    var texture: Texture? { get }

    /// The point, in the drawable region of the node, that corresponds to the node’s position.
    /// - Note: You specify the value for this property in the unit coordinate space.
    var anchorPoint: Point { get set }

    /// The dimensions of the drawable node, in points.
    var size: Size { get }

    /// Render the node using the renderer.
    func render<R: Renderer>(with renderer: R)
}

extension DrawableNode {
    /// The frame of the drawable node, relative to the parent.
    /// - ToDo: Take rotation into account.
    public var frame: Rect {
        return Rect(
            origin: Point(
                x: position.x - anchorPoint.x * size.width,
                y: position.y - anchorPoint.y * size.height
            ),
            size: size
        )
    }
}
