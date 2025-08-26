import SDL

open class Scene: Node {
    /// The color to clear the screen to before rendering the scene nodes.
    public var backgroundColor: Color = .black

    /// A Boolean value that determines whether the scene ignores sibling order when rendering drawable nodes.
    /// 
    /// When `true`, drawable nodes are grouped by texture and rendered to minimize texture binding changes,
    /// which can improve rendering performance. Z-position ordering is still honored - nodes are first
    /// sorted by z-position, then grouped by texture within each z-position layer.
    /// When `false` (default), nodes are rendered in strict z-position and sibling order.
    public var ignoresSiblingOrder: Bool = false

    /// The pre-sorted list of the scene's `DrawableNode`s.
    private var drawableNodes: [DrawableNode] = []

    /// The sum of the `children` update count of all the nodes in the scene for the last render.
    private var lastChildrenUpdateCount: UInt64 = 0

    /// The sum of the `zPosition` update count of all the nodes in the scene for the last render.
    private var lastZPositionUpdateCount: UInt64 = 0

    /// Tracks whether the ignoresSiblingOrder setting has changed, requiring a resort.
    private var lastIgnoresSiblingOrder: Bool = false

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
            lastIgnoresSiblingOrder = ignoresSiblingOrder
        }
        // Otherwise, if the scene hierarchy has had any `zPosition` property update since the last call to this
        // function, we only need to resort the `drawableNodes` array.
        else if currentZPositionUpdateCount != lastZPositionUpdateCount || lastIgnoresSiblingOrder != ignoresSiblingOrder {
            resortDrawableNodes()
            lastZPositionUpdateCount = currentZPositionUpdateCount
            lastIgnoresSiblingOrder = ignoresSiblingOrder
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
                // First sort by z-position (z-position ordering is always honored)
                if lhs.element.worldZPosition != rhs.element.worldZPosition {
                    return lhs.element.worldZPosition < rhs.element.worldZPosition
                }
                
                // Within the same z-position, behavior depends on ignoresSiblingOrder
                if ignoresSiblingOrder {
                    // Group by texture to minimize texture binding changes
                    let lhsTextureId = lhs.element.texture.map(ObjectIdentifier.init)
                    let rhsTextureId = rhs.element.texture.map(ObjectIdentifier.init)
                    
                    if lhsTextureId != rhsTextureId {
                        // Nodes with nil texture sort together (before textured nodes)
                        return (lhsTextureId?.hashValue ?? -1) < (rhsTextureId?.hashValue ?? -1)
                    }
                }
                
                // Fall back to original sibling order
                return lhs.offset < rhs.offset
            })
            .map { $0.element }
    }
}
