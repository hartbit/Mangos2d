import SDL

open class Scene: Node {
    /// The color to clear the screen to before rendering the scene nodes.
    public var backgroundColor: Color = .black

    /// The pre-sorted list of the scene's `DrawableNode`s.
    private var drawableNodes: [DrawableNode] = []

    /// The sum of the `children` update count of all the nodes in the scene for the last render.
    private var lastChildrenUpdateCount: UInt64 = 0

    /// The sum of the `zPosition` update count of all the nodes in the scene for the last render.
    private var lastZPositionUpdateCount: UInt64 = 0

    public override init() {
        super.init()
        userInteractionEnabled = true
    }
}

extension Scene {
    internal func render<R: Renderer>(with renderer: R) {
        updateDrawableNodesIfNeeded()

        // Render the scene's background color.
        renderer.setDrawColor(backgroundColor)
        renderer.clear()

        // Render all drawable nodes.
        for node in drawableNodes {
            if !node.hasInheritedHidden {
                node.render(with: renderer)
            }
        }

        renderer.present()
    }

    private func updateDrawableNodesIfNeeded() {
        let (currentChildrenUpdateCount, currentZPositionUpdateCount) = totalUpdateCounts()

        // If the scene hierarchy has had any `children` property update since the last call to this function, we need
        // to rebuild and resort the `drawableNodes` array.
        if currentChildrenUpdateCount != lastChildrenUpdateCount {
            rebuildDrawableNodes()
            resortDrawableNodes()
            lastChildrenUpdateCount = currentChildrenUpdateCount
            lastZPositionUpdateCount = currentZPositionUpdateCount
        }
        // Otherwise, if the scene hierarchy has had any `zPosition` property update since the last call to this
        // function, we only need to resort the `drawableNodes` array.
        else if currentZPositionUpdateCount != lastZPositionUpdateCount {
            resortDrawableNodes()
            lastZPositionUpdateCount = currentZPositionUpdateCount
        }
    }

    private func rebuildDrawableNodes() {
        drawableNodes.removeAll()
        collectDrawableNodes(from: self)
    }

    private func collectDrawableNodes(from node: Node) {
        if let drawableNode = node as? DrawableNode {
            drawableNodes.append(drawableNode)
        }

        for child in node.children {
            collectDrawableNodes(from: child)
        }
    }

    private func resortDrawableNodes() {
        drawableNodes = drawableNodes
            .enumerated()
            .sorted(by: { lhs, rhs in
                lhs.element.worldZPosition < rhs.element.worldZPosition ||
                (lhs.element.worldZPosition == rhs.element.worldZPosition && lhs.offset < rhs.offset)
            })
            .map { $0.element }
    }
}
