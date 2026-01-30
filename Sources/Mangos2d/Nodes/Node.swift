import Foundation

fileprivate let maxDfsRange = 0...Int.max-1

@MainActor
open class Node {
    /// The node's assignable name.
    public var name: String? = nil

    /// The opacity of the node relative to its parent node.
    public var alpha: Double = 1.0 {
        didSet {
            setInheritedAlphaDirty()
        }
    }

    /// Whether the node is hidden or not.
    public var isHidden: Bool = false {
        didSet {
            setInheritedHiddenDirty()
        }
    }

    /// Whether actions on the node and its descendants are processed.
    public var isPaused: Bool = false

    /// A speed modifier applied to all actions executed by a node and its descendants.
    public var speed: Double = 1.0

    /// Whether the node is interactive.
    public var userInteractionEnabled: Bool = false

    /// The position of the node in its parent’s coordinate system.
    public var position: Point = .zero {
        didSet {
            setWorldTransformDirty()
        }
    }

    /// The height of the node relative to its parent.
    public var zPosition: Double = 0 {
        didSet {
            setWorldZPositionDirty()
        }
    }

    /// The Euler rotation about the z axis (in radians).
    /// - Note: The default value is 0.0, which indicates no rotation. A positive value indicates a counterclockwise
    /// rotation. When the coordinate system is rotated, it affects the node and its descendants. The rotation affects
    /// the node’s frame property, hit testing, rendering, and other similar characteristics.
    public var zRotation: Double = 0 {
        didSet {
            setWorldTransformDirty()
        }
    }

    /// A scaling factor that multiplies the width and height of a node and its children.
    /// - Note: The scale property scales the width and height of the node and all of its descendants. The scale value
    /// affects how a node’s frame is calculated, its hit test area, how it is drawn, and other similar characteristics.
    /// The default value is (1.0, 1.0).
    public var scale: Scale = .identity {
        didSet {
            setWorldTransformDirty()
        }
    }

    /// Sets the x and y-coordinate scale to the same value.
    /// - Parameter scale: The value to set the scale to.
    public func setScale(_ scale: Double) {
        self.scale = Scale(x: scale, y: scale)
    }

    /// The children of the node.
    public private(set) var children: [Node] = []

    /// The parent of the node.
    private weak var parent: Node?

    /// The render queue handling the node when the node is in the active scene.
    internal var renderQueue: RenderQueue?

    /// The depth-first search index range (when entering and leaving this node).
    private var dfsRange: ClosedRange<Int> = maxDfsRange

    /// The actions currently running on the node.
    private var runningActions: [String: (action: Action, context: ActionContext, elapsedTime: TimeInterval)] = [:]

    /// The cached world transform matrix of this node.
    private var worldTransformCache: Matrix = .identity

    /// Whether the cached world transform matrix of this node is dirty.
    private var isWorldTransformDirty: Bool = true

    /// The cached world zPosition.
    private var worldZPositionCache: Double = 0

    /// Whether the cached world transform matrix of this node is dirty.
    private var isWorldZPositionDirty: Bool = true

    /// The total number of updates made to the children property.
    private var childrenUpdateCount: UInt64 = 0

    /// The cached inherited alpha value, taking into account the alpha of all ancestors.
    private var inheritedAlphaCache: Double = 1

    /// Whether the cached inherited alpha value is dirty.
    private var isInheritedAlphaDirty: Bool = true

    /// The cached inherited hidden state, taking into account the hidden state of all ancestors.
    private var hasInheritedHiddenCache: Bool = false

    /// Whether the cached inherited hidden state is dirty.
    private var isInheritedHiddenDirty: Bool = true

    public init() {}

    open func update(deltaTime: Double) {
        guard !isPaused else { return }

        let dt = deltaTime * speed
        for (key, var actionInfo) in runningActions {
            actionInfo.action.update(self, context: &actionInfo.context, deltaTime: dt)
            actionInfo.elapsedTime += dt
            if actionInfo.elapsedTime >= actionInfo.action.duration {
                runningActions.removeValue(forKey: key)
            } else {
                runningActions[key] = actionInfo
            }
        }

        for child in children {
            child.update(deltaTime: deltaTime)
        }
    }

    /// Callback when the node enters the presented scene.
    open func onEnter() {}

    /// Callback called when the node is inside a scene that finished its transition as the new presented scene.
    open func onEnterTransitionDidFinish() {}

    /// Callback called when the node is inside a scene that started its transition out of the presented scene.
    open func onExitTransitionDidStart() {}

    /// Callback when the node exits the presented scene.
    open func onExit() {}

    internal func setWorldTransformDirty() {
        isWorldTransformDirty = true
        for child in children {
            child.setWorldTransformDirty()
        }
    }
}

// MARK: - Node Hierarchy

extension Node {
    /// The root node of the current node hierarchy.
    public var rootNode: Node {
        return parent?.rootNode ?? self
    }

    /// Adds a node to the end of the node's list of children.
    /// - Parameters:
    ///     - node: The node to add. The node must not already have a parent.
    public func addChild(_ node: Node) {
        insertChild(node, at: children.endIndex)
    }

    /// Removes the node from its parent.
    public func removeFromParent() {
        parent?.removeChildren(in: [self])
    }

    /// Moves the node to a new parent node in the scene.
    /// - Parameters:
    ///     - parent: A Node object to move the receiver to.
    /// - Note: The node maintains its current position in scene coordinates.
    public func move(toParent parent: Node) {
        // TODO: Don't trigger onExit and onEnter during if called from presentScene.
        removeFromParent()
        parent.addChild(self)
        // TODO: Set the node's position to maintain its previous position in scene coordinates.
    }

    /// Inserts a node into the node's list of child nodes at a specific index.
    /// - Parameters:
    ///     - node: The node to insert. The node must not already have a parent.
    ///     - index: The index to insert the node at.
    public func insertChild(_ node: Node, at index: Int) {
        precondition(node.parent == nil, "Cannot add a node that already has a parent")
        precondition(node !== self, "Cannot add a node to itself")
        precondition(!inParentHierarchy(of: node), "Cannot add a node that would create a circular reference")
        
        children.insert(node, at: index)
        childrenUpdateCount += 1
        node.parent = self
        node.setWorldTransformDirty()
        node.setWorldZPositionDirty()
        node.setInheritedAlphaDirty()
        node.setInheritedHiddenDirty()

        node.assignDFSRange(state: .initial(index: index))

        if let renderQueue {
            node.onEnterRecursive(renderQueue)
        }
    }

    /// Removes all of the node's children.
    public func removeAllChildren() {
        for child in children {
            child.removeFromHierarchy()
        }

        children.removeAll()
        childrenUpdateCount += 1
    }

    /// Removes a list of children from the node.
    /// - Paramters:
    ///     - nodes: The nodes to remove.
    public func removeChildren(in nodes: [Node]) {
        let nodesToRemove = Set(nodes.map { ObjectIdentifier($0) })
        for (childIndex, child) in children.enumerated().reversed() {
            if nodesToRemove.contains(ObjectIdentifier(child)) {
                child.removeFromHierarchy()
                children.remove(at: childIndex)
                childrenUpdateCount += 1
            }
        }
    }

    /// Returns the first child of the node with a specific name.
    /// - Parameters:
    ///     - name: The name of the node to search for.
    /// - Returns: The found node, or nil if no node was found.
    public func child(withName name: String) -> Node? {
        var result: Node? = nil
        enumerateChildren(withName: name) { node, stop in
            result = node
            stop = true
        }
        return result
    }

    /// Returns an array of nodes that match the name parameter.
    /// - Parameters:
    ///     - name: The name of the ndoes to search for.
    /// - Returns: The array of nodes that match the name.
    public subscript(_ name: String) -> [Node] {
        get {
            var result: [Node] = []
            enumerateChildren(withName: name) { node, stop in
                result.append(node)
            }
            return result
        }
    }

    /// Returns all the children of the node that share a name.
    /// - Parameters:
    ///     - name: The name of the nodes to search for.
    ///     - block: The callback called for each found node.
    public func enumerateChildren(
        withName name: String,
        using block: (_ node: Node, _ stop: inout Bool) -> Void
    ) {
        if name.hasPrefix("//") {
            let substring = name[name.index(name.startIndex, offsetBy: 2)...]
            rootNode.enumerateChildren(withName: substring, recursive: true, using: block)
        } else if name.hasPrefix("/") {
            if name.count == 1 {
                var stop = false
                block(rootNode, &stop)
                return
            } else {
                let substring = name[name.index(name.startIndex, offsetBy: 1)...]
                rootNode.enumerateChildren(withName: substring, recursive: false, using: block)
            }
        } else {
            enumerateChildren(withName: name[...], recursive: false, using: block)
        }
    }

    /// Returns a boolean value that indicates whether the node is a descendant of the target node.
    /// - Parameters:
    ///     - node: The target node.
    public func inParentHierarchy(of node: Node) -> Bool {
        if let parent {
            if parent === node {
                return true
            } else {
                return parent.inParentHierarchy(of: node)
            }
        } else {
            return false
        }
    }

    /// Distributes children horizontally centered around the node's position.
    /// - Parameters:
    ///     - spacing: The spacing between children.
    public func distributeChildrenHorizontally(spacing: Double) {
        for (index, child) in children.enumerated() {
            child.position = Point(
                x: (Double(2 * index - children.count - 1) / 2) * spacing,
                y: 0
            )
        }
    }

    /// Distributes children vertically centered around the node's position..
    /// - Parameters:
    ///     - spacing: The spacing between children.
    public func distributeChildrenVertically(spacing: Double) {
        for (index, child) in children.enumerated() {
            child.position = Point(
                x: 0,
                y: (Double(2 * index - children.count - 1) / 2) * spacing
            )
        }
    }

    internal func onEnterRecursive(_ renderQueue: RenderQueue) {
        self.renderQueue = renderQueue

        if let renderableNode = self as? RenderableNode {
            renderQueue.addNode(renderableNode)
        }

        onEnter()

        for child in children {
            child.onEnterRecursive(renderQueue)
        }
    }

    internal func onEnterTransitionDidFinishRecursive() {
        onEnterTransitionDidFinish()

        for child in children {
            child.onEnterTransitionDidFinishRecursive()
        }
    }

    internal func onExitTransitionDidStartRecursive() {
        for child in children.reversed() {
            child.onExitTransitionDidStartRecursive()
        }

        onExitTransitionDidStart()
    }

    internal func onExitRecursive() {
        for child in children.reversed() {
            child.onExitRecursive()
        }

        onExit()

        if let renderableNode = self as? RenderableNode {
            renderQueue!.removeNode(renderableNode)
        }

        renderQueue = nil
    }

    /// Check if this node comes before another in depth-first search order.
    /// - Parameter other: The other node.
    /// - Note: This operation is O(1).
    /// - Note: Requires that both nodes are in the same tree.
    internal func isBefore(_ other: Node) -> Bool {
        assert(rootNode === other.rootNode)
        return dfsRange.lowerBound < other.dfsRange.lowerBound
    }

    /// Check if this node is an ancestor of another.
    /// - Parameter other: The other node.
    /// - Note: This operation is O(1). 
    /// - Note: Requires that both nodes are in the same tree.
    internal func isAncestor(of other: Node) -> Bool {
        assert(rootNode === other.rootNode)
        return dfsRange.contains(other.dfsRange) && self !== other
    }

    private enum AssignState {
        case initial(index: Int)
        case subsequent(child: Node, count: Int)
    }

    private func assignDFSRange(state: AssignState) {
        let availableRange = parent.map { parent in
            let selfIndex: Int
            switch state {
            case .initial(index: let index):
                selfIndex = index
            case .subsequent:
                selfIndex = parent.children.firstIndex(where: { $0 === self })!
            }

            let lowerBound: Int
            let upperBound: Int

            if selfIndex > 0 {
                // The available start is the previous sibling's end index + 1.
                lowerBound = parent.children[selfIndex - 1].dfsRange.upperBound + 1
            } else {
                // If if there is no previous node, its the parent's start index + 1.
                lowerBound = parent.dfsRange.lowerBound + 1
            }

            if selfIndex < parent.children.count - 1 {
                // The available end is the next sibling's start index - 1.
                upperBound = parent.children[selfIndex + 1].dfsRange.lowerBound - 1
            } else {
                // If there is no next sibling, its the parent's end index - 1.
                upperBound = parent.dfsRange.upperBound - 1
            }

            // Return the range, making sure that end doesn't end up less than start.
            return lowerBound...max(lowerBound, upperBound)
        } ?? (maxDfsRange.lowerBound+1)...(maxDfsRange.upperBound-1)

        var nodeCount: Int
        switch state {
        case .initial:
            nodeCount = 0
            countNodes(into: &nodeCount)
        case .subsequent(child: let child, count: let count):
            nodeCount = count
            countNodes(into: &nodeCount, skippingChild: child)
        }

        let requiredSpace = nodeCount * 2
        guard availableRange.count >= requiredSpace else {
            guard let parent else {
                fatalError("Integer space exhausted - cannot add more nodes")
            }

            parent.assignDFSRange(state: .subsequent(child: self, count: nodeCount))
            return
        }

        // Calculate the available space between each node index.
        let spacing = (availableRange.count - requiredSpace) / (requiredSpace + 1)

        // Assign numbers to the child and all its children, recursively.
        var counter = availableRange.lowerBound + spacing
        let step = 1 + spacing
        assignDFSNumbers(counter: &counter, step: step)
    }

    private func assignDFSNumbers(counter: inout Int, step: Int) {
        let lowerBound = counter
        counter += step

        for child in children {
            child.assignDFSNumbers(counter: &counter, step: step)
        }

        let upperBound = counter
        counter += step
        dfsRange = lowerBound...upperBound
    }

    private func countNodes(into counter: inout Int, skippingChild: Node? = nil) {
        counter += 1
        for child in children {
            if child !== skippingChild {
                child.countNodes(into: &counter)
            }
        }
    }

    @discardableResult
    private func enumerateChildren(
        withName name: Substring,
        recursive: Bool,
        using block: (_ node: Node, _ stop: inout Bool) -> Void
    ) -> Bool {
        var head: Substring = name
        var tail: Substring? = nil
        var isTailRecursive = false
        if let separatorIndex = name.firstIndex(where: { $0 == "/" }) {
            head = name[..<separatorIndex]
            isTailRecursive = name[separatorIndex...].hasPrefix("//")
            let tailIndex = name.index(separatorIndex, offsetBy: isTailRecursive ? 2 : 1)
            tail = name[tailIndex...]
        }

        switch head {
        case ".":
            if let tail {
                if isTailRecursive {
                    for child in children {
                        if !child.enumerateChildren(withName: tail, recursive: true, using: block) {
                            return false
                        }
                    }
                } else {
                    if !enumerateChildren(withName: tail, recursive: false, using: block) {
                        return false
                    }
                }
            } else {
                var stop = false
                block(self, &stop)
                if stop {
                    return false
                }
            }

        case "..":
            if let parent {
                if let tail {
                    if !parent.enumerateChildren(
                        withName: tail, recursive: isTailRecursive, using: block)
                    {
                        return false
                    }
                } else {
                    var stop = false
                    block(parent, &stop)
                    if stop {
                        return false
                    }
                }
            }

        default:
            let regex = convertWildcardToRegex(head)

            if recursive && tail == nil && (self.name ?? "").wholeMatch(of: regex) != nil {
                var stop = false
                block(self, &stop)
                if stop {
                    return false
                }
            }

            for child in children {
                if child.name?.wholeMatch(of: regex) != nil {
                    if let tail {
                        if !child.enumerateChildren(
                            withName: tail, recursive: isTailRecursive, using: block)
                        {
                            return false
                        }
                    } else if !recursive {
                        var stop = false
                        block(child, &stop)
                        if stop {
                            return false
                        }
                    }
                }

                if recursive {
                    if !child.enumerateChildren(withName: name, recursive: true, using: block) {
                        return false
                    }
                }
            }
        }

        return true
    }

    private func convertWildcardToRegex(_ pattern: Substring) -> Regex<Substring> {
        let regex = String(pattern)
            .replacing(/[.+?^$(){}|\\]/, with: "\\$0")
            .replacing(/\*/, with: ".*")
        return try! Regex(regex)
    }

    internal func removeFromHierarchy(onExitDisabled: Bool = false) {
        if !onExitDisabled && renderQueue != nil {
            onExitRecursive()
        }

        parent = nil
        setWorldTransformDirty()
        setWorldZPositionDirty()
        setInheritedAlphaDirty()
        setInheritedHiddenDirty()
    }
}

//MARK: - Actions

extension Node {
    /// Adds an action to the list of actions executed by the node.
    /// - Parameters:
    ///     - action: The action to perform.
    public func run(_ action: Action) {
        run(action, withKey: UUID().uuidString)
    }

    /// Adds an identifiable action to the list of actions executed by the node.
    /// - Parameters:
    ///     - action: The action to perform.
    ///     - key: A unique key used to identify the action.
    public func run(_ action: Action, withKey key: String) {
        let context = action.start(with: self)
        runningActions[key] = (action, context, 0)
    }

    /// Adds an action to the list of actions executed by the node and schedules the argument block to be run upon
    /// completion of the action.
    /// - Parameters:
    ///     - action: The action to perform.
    ///     - block: A completion block called when the action completes.
    public func run(_ action: Action, completion block: @escaping () -> Void) {
        run(.sequence([action, .run(block)]))
    }

    /// Returns an action associated with a specific key.
    /// - Parameters:
    ///     - key: A string that uniquely identifies an action.
    /// - Returns: If an action exists that matches the key, the action object is returned. Otherwise, nil is returned.
    public func action(forKey key: String) -> Action? {
        return runningActions[key]?.action
    }

    /// Returns a Boolean value that indicates whether the node is executing actions.
    /// - Returns: true if the node has any executing actions; otherwise false.
    public func hasActions() -> Bool {
        return !runningActions.isEmpty
    }

    /// Ends and removes all actions from the node.
    public func removeAllActions() {
        runningActions.removeAll()
    }

    /// Removes an action associated with a specific key.
    /// - Parameters:
    ///     - key: A string that uniquely identifies an action. 
    public func removeAction(forKey key: String) {
        runningActions.removeValue(forKey: key)
    }
}

//MARK: - Geometry

extension Node {
    /// The world transform matrix of this node.
    internal var worldTransform: Matrix {
        if isWorldTransformDirty {
            let localTransform = Matrix(translation: position, rotation: zRotation, scale: scale)
            worldTransformCache = parent.map { $0.worldTransform * localTransform } ?? localTransform
            isWorldTransformDirty = false
        }

        return worldTransformCache
    }

    /// The world zPosition of this node.
    internal var worldZPosition: Double {
        if isWorldZPositionDirty {
            worldZPositionCache = parent.map { $0.worldZPosition + zPosition } ?? zPosition
            isWorldZPositionDirty = false
        }

        return worldZPositionCache
    }

    internal var inheritedAlpha: Double {
        if isInheritedAlphaDirty {
            inheritedAlphaCache = parent.map { $0.inheritedAlpha * alpha } ?? alpha
            isInheritedAlphaDirty = false
        }

        return inheritedAlphaCache
    }

    internal var hasInheritedHidden: Bool {
        if isInheritedHiddenDirty {
            hasInheritedHiddenCache = parent.map { $0.hasInheritedHidden || isHidden } ?? isHidden
            isInheritedHiddenDirty = false
        }

        return hasInheritedHiddenCache
    }

    private func setWorldZPositionDirty() {
        isWorldZPositionDirty = true

        if let renderQueue, let renderableNode = self as? RenderableNode {
            renderQueue.onZPositionChanged(renderableNode)
        }

        for child in children {
            child.setWorldZPositionDirty()
        }
    }

    private func setInheritedAlphaDirty() {
        isInheritedAlphaDirty = true
        for child in children {
            child.setInheritedAlphaDirty()
        }
    }

    private func setInheritedHiddenDirty() {
        isInheritedHiddenDirty = true
        for child in children {
            child.setInheritedHiddenDirty()
        }
    }
}
