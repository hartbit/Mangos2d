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

    /// The pre-sorted list of the scene's `RenderComponent`s with their associated nodes.
    private var renderComponents: [(RenderComponent, RenderableNode)] = []

    /// The sum of the `children` update count of all the nodes in the scene for the last render.
    private var lastChildrenUpdateCount: UInt64 = 0

    /// The sum of the `zPosition` update count of all the nodes in the scene for the last render.
    private var lastZPositionUpdateCount: UInt64 = 0

    /// Tracks whether the ignoresSiblingOrder setting has changed, requiring a resort.
    private var lastIgnoresSiblingOrder: Bool = false

    public override init() {
        super.init()
        userInteractionEnabled = true
        scene = self
    }
}

extension Scene {
    internal func render<R: Renderer>(with renderer: R) {
        updateRenderComponentsIfNeeded()

        // Render the scene's background color.
        renderer.setDrawColor(backgroundColor)
        renderer.clear()

        // Render all render components.
        for (component, node) in renderComponents {
            if !node.hasInheritedHidden {
                component.render(
                    with: renderer,
                    anchorPoint: node.anchorPoint,
                    worldTransform: node.worldTransform,
                    color: node.color,
                    inheritedAlpha: node.inheritedAlpha
                )
            }
        }

        renderer.present()
    }

    private func updateRenderComponentsIfNeeded() {
        let (currentChildrenUpdateCount, currentZPositionUpdateCount) = totalUpdateCounts()

        // If the scene hierarchy has had any `children` property update since the last call to this function, we need
        // to rebuild and resort the `renderComponents` array.
        if currentChildrenUpdateCount != lastChildrenUpdateCount {
            rebuildRenderComponents()
            resortRenderComponents()
            lastChildrenUpdateCount = currentChildrenUpdateCount
            lastZPositionUpdateCount = currentZPositionUpdateCount
            lastIgnoresSiblingOrder = ignoresSiblingOrder
        }
        // Otherwise, if the scene hierarchy has had any `zPosition` property update since the last call to this
        // function, we only need to resort the `renderComponents` array.
        else if currentZPositionUpdateCount != lastZPositionUpdateCount || lastIgnoresSiblingOrder != ignoresSiblingOrder {
            resortRenderComponents()
            lastZPositionUpdateCount = currentZPositionUpdateCount
            lastIgnoresSiblingOrder = ignoresSiblingOrder
        }
    }

    private func rebuildRenderComponents() {
        renderComponents.removeAll()
        collectRenderComponents(from: self)
    }

    private func collectRenderComponents(from node: Node) {
        if let renderableNode = node as? RenderableNode {
            for component in renderableNode.renderComponents {
                renderComponents.append((component, renderableNode))
            }
        }

        for child in node.children {
            collectRenderComponents(from: child)
        }
    }

    private func resortRenderComponents() {
        renderComponents = renderComponents
            .enumerated()
            .sorted(by: { lhs, rhs in
                let lhsNode = lhs.element.1
                let rhsNode = rhs.element.1
                
                // First sort by z-position (z-position ordering is always honored)
                if lhsNode.worldZPosition != rhsNode.worldZPosition {
                    return lhsNode.worldZPosition < rhsNode.worldZPosition
                }
                
                // Within the same z-position, behavior depends on ignoresSiblingOrder
                if ignoresSiblingOrder {
                    // Group by texture to minimize texture binding changes
                    let lhsComponent = lhs.element.0
                    let rhsComponent = rhs.element.0
                    let lhsTextureId = ObjectIdentifier(lhsComponent.texture)
                    let rhsTextureId = ObjectIdentifier(rhsComponent.texture)
                    
                    if lhsTextureId != rhsTextureId {
                        return lhsTextureId.hashValue < rhsTextureId.hashValue
                    }
                }
                
                // Fall back to original sibling order
                return lhs.offset < rhs.offset
            })
            .map { $0.element }
    }
}
