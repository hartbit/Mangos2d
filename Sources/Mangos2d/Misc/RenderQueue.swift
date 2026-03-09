import Algorithms

@MainActor
internal class RenderQueue {
    typealias RenderPair = (node: RenderableNode, component: RenderComponent)

    private static let fullSortThreshold = 0.1

    private var sortedComponents: [RenderPair] = []
    private var dirtyNodes: Set<ObjectIdentifier> = []
    private var needsFullSort = false

    var ignoresSiblingOrder: Bool = false {
        didSet {
            if ignoresSiblingOrder != oldValue {
                needsFullSort = true
            }
        }
    }

    #if DEBUG
    internal var debugRenderCallback: ((RenderableNode, RenderComponent) -> Void)?
    #endif

    func addNode(_ node: RenderableNode) {
        for component in node.renderComponents {
            let pair = (node: node, component: component)

            if needsFullSort || !dirtyNodes.isEmpty {
                sortedComponents.append(pair)
                needsFullSort = true
                dirtyNodes.removeAll()
            } else {
                // Binary search for insertion point
                let index = sortedComponents.partitioningIndex { isLessThan(pair, $0) }
                sortedComponents.insert(pair, at: index)
            }
        }
    }

    func removeNode(_ node: RenderableNode) {
        dirtyNodes.remove(ObjectIdentifier(node))
        sortedComponents.removeAll { $0.node === node }
    }

    func onZPositionChanged(_ node: RenderableNode) {
        guard !needsFullSort else { return }
        dirtyNodes.insert(ObjectIdentifier(node))
        checkFullSortThreshold()
    }

    func onRenderComponentsChanged(_ node: RenderableNode) {
        guard !needsFullSort else { return }
        dirtyNodes.insert(ObjectIdentifier(node))
        checkFullSortThreshold()
    }

    func onComponentsChanged(_ node: RenderableNode) {
        removeNode(node)
        addNode(node)
    }

    func render(with renderer: Renderer) {
        if needsFullSort {
            performFullSort()
        } else if !dirtyNodes.isEmpty {
            performIncrementalSort()
        }

        for (node, component) in sortedComponents {
            if !node.hasInheritedHidden {
                #if DEBUG
                debugRenderCallback?(node, component)
                #endif

                component.render(
                    with: renderer,
                    worldTransform: node.worldTransform,
                    inheritedAlpha: node.inheritedAlpha
                )
            }
        }
    }

    private func performFullSort() {
        sortedComponents.sort(by: isLessThan)
        needsFullSort = false
        dirtyNodes.removeAll()
    }

    private func performIncrementalSort() {
        if dirtyNodes.count == 1 {
            performSingleNodeReinsert()
        } else {
            performBatchIncrementalSort()
        }

        dirtyNodes.removeAll()
    }

    private func performSingleNodeReinsert() {
        guard let nodeId = dirtyNodes.first else { return }

        // Extract all components for this node.
        var componentsToReinsert: [RenderPair] = []
        sortedComponents.removeAll { pair in
            if ObjectIdentifier(pair.node) == nodeId {
                componentsToReinsert.append(pair)
                return true
            } else {
                return false
            }
        }

        // Reinsert each component in the correct position.
        for pair in componentsToReinsert {
            let index = sortedComponents.partitioningIndex { isLessThan(pair, $0) }
            sortedComponents.insert(pair, at: index)
        }
    }

    private func performBatchIncrementalSort() {
        var cleanComponents: [RenderPair] = []
        var dirtyComponents: [RenderPair] = []

        cleanComponents.reserveCapacity(sortedComponents.count)
        dirtyComponents.reserveCapacity(dirtyNodes.count * 2)

        for pair in sortedComponents {
            if dirtyNodes.contains(ObjectIdentifier(pair.node)) {
                dirtyComponents.append(pair)
            } else {
                cleanComponents.append(pair)
            }
        }

        dirtyComponents.sort(by: isLessThan)
        sortedComponents = merge(cleanComponents, dirtyComponents)
    }

    private func isLessThan(_ lhs: RenderPair, _ rhs: RenderPair) -> Bool {
        // First, always sort by z-position.
        if lhs.node.worldZPosition != rhs.node.worldZPosition {
            return lhs.node.worldZPosition < rhs.node.worldZPosition
        }

        if ignoresSiblingOrder {
            // When ignoring sibling order, sort by texture for batching across nodes.
            switch (lhs.component.texture, rhs.component.texture) {
            case (nil, .some(_)):
                return true
            case (.some(_), nil):
                return false
            case (.some(let lhsTexture), .some(let rhsTexture)) where lhsTexture !== rhsTexture:
                return ObjectIdentifier(lhsTexture) < ObjectIdentifier(rhsTexture)
            default:
                // Then by depth-first search order.
                return lhs.node.isBefore(rhs.node)
            }
        } else {
            // When respecting sibling order, sort by depth-first search order.
            if lhs.node !== rhs.node {
                return lhs.node.isBefore(rhs.node)
            }

            // Within the same node, sort by texture for local batching.
            switch (lhs.component.texture, rhs.component.texture) {
            case (nil, .some(_)):
                return true
            case (.some(_), nil):
                return false
            case (.some(let lhsTexture), .some(let rhsTexture)) where lhsTexture !== rhsTexture:
                return ObjectIdentifier(lhsTexture) < ObjectIdentifier(rhsTexture)
            default:
                return true
            }
        }
    }

    private func merge(_ array1: [RenderPair], _ array2: [RenderPair]) -> [RenderPair] {
        var result: [RenderPair] = []
        result.reserveCapacity(array1.count + array2.count)

        var i = 0, j = 0

        while i < array1.count && j < array2.count {
            if isLessThan(array1[i], array2[j]) {
                result.append(array1[i])
                i += 1
            } else {
                result.append(array2[j])
                j += 1
            }
        }

        result.append(contentsOf: array1[i...])
        result.append(contentsOf: array2[j...])

        return result
    }

    #if DEBUG
    /// Returns a mapping from node ObjectIdentifier to its first render order index.
    internal func renderOrderMap() -> [ObjectIdentifier: Int] {
        var map: [ObjectIdentifier: Int] = [:]
        for (index, pair) in sortedComponents.enumerated() {
            let id = ObjectIdentifier(pair.node)
            if map[id] == nil {
                map[id] = index
            }
        }
        return map
    }
    #endif

    private func checkFullSortThreshold() {
        let uniqueNodeCount = Set(sortedComponents.map { ObjectIdentifier($0.node) }).count
        if dirtyNodes.count > Int(Double(uniqueNodeCount) * RenderQueue.fullSortThreshold) {
            needsFullSort = true
            dirtyNodes.removeAll()
        }
    }
}
