import Foundation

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

    /// Whether the node survives scene transitions.
    public var survivesSceneTransition: Bool = false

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
            zPositionUpdateCount += 1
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

    /// The scene the node is currently in.
    internal weak var scene: Scene? = nil

    /// Whether the node is in an active scene.
    private var inActiveScene: Bool = false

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

    /// The total number of udpates made to the zPosition property.
    private var zPositionUpdateCount: UInt64 = 0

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
    }

    /// Callback when the node enters the presented scene.
    open func onEnter() {
        for child in children {
            child.onEnter()
        }

        inActiveScene = true
    }

    /// Callback called when the node is inside a scene that finished its transition as the new presented scene.
    open func onEnterTransitionDidFinish() {
        for child in children {
            child.onEnterTransitionDidFinish()
        }
    }

    /// Callback called when the node is inside a scene that started its transition out of the presented scene.
    open func onExitTransitionDidStart() {
        for child in children {
            child.onExitTransitionDidStart()
        }
    }

    /// Callback when the node exits the presented scene.
    open func onExit() {
        inActiveScene = false

        for child in children {
            child.onExit()
        }
    }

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
        insertChild(node, at: children.count)
    }

    /// Removes the node from its parent.
    public func removeFromParent() {
        parent?.removeChildren(in: [self])
    }

    /// Moves the node to a new parent node in the scene.
    /// - Parameters:
    ///     - parent: A Node object to move the receiver to. This node must be in the same scene as the node’s current parent.
    /// - Note: The node maintains its current position in scene coordinates.
    public func move(toParent parent: Node) {
        precondition(parent.scene === scene, "Cannot move node a to a parent in a different scene")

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
        node.setSceneRecursive(scene)
        node.setWorldTransformDirty()
        node.setWorldZPositionDirty()
        node.setInheritedAlphaDirty()
        node.setInheritedHiddenDirty()

        if inActiveScene && !(self is Scene) {
            node.onEnter()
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

    private func removeFromHierarchy() {
        if inActiveScene && !(self is Scene) {
            onExit()
        }

        parent = nil
        setSceneRecursive(nil)
        setWorldTransformDirty()
        setWorldZPositionDirty()
        setInheritedAlphaDirty()
        setInheritedHiddenDirty()
    }

    private func setSceneRecursive(_ scene: Scene?) {
        self.scene = scene

        for child in children {
            child.setSceneRecursive(scene)
        }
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

    /// The total number of updates for the `children` and `zPosition` properties over this node and all its children.
    /// - Returns: A tuple with:
    ///     - children: the total number of updates to the `children` property over this node and all its children.
    ///     - zPosition: the total number of updates to the `zPosition` property over this node and all its children.
    internal func totalUpdateCounts() -> (children: UInt64, zPosition: UInt64) {
        return children.reduce((children: childrenUpdateCount, zPosition: zPositionUpdateCount)) { acc, child in
            let childCounts = child.totalUpdateCounts()
            return (
                children: acc.children + childCounts.children,
                zPosition: acc.zPosition + childCounts.zPosition
            )
        }
    }

    private func setWorldZPositionDirty() {
        isWorldZPositionDirty = true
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
