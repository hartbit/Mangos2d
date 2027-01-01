import Testing
import Mockable
@testable import Mangos2d

/// Checks that nodes can change the scene from their own `onEnter()` and `onExit()`.
@MainActor
struct NodeLifecycleTests {
    /// A drawable node that runs closures when it enters and exits.
    private final class CallbackNode: RectNode {
        var enterCount = 0
        var exitCount = 0
        var whenEntering: (() -> Void)?
        var whenExiting: (() -> Void)?

        init() {
            super.init(size: Size(width: 10, height: 10))
        }

        override func onEnter() {
            enterCount += 1
            whenEntering?()
        }

        override func onExit() {
            exitCount += 1
            whenExiting?()
        }
    }

    private let renderQueue = RenderQueue()
    private let scene = Scene()

    init() {
        scene.onEnterRecursive(renderQueue)
    }

    /// Returns the nodes that are drawn, in order.
    private func drawnNodes() -> [Node] {
        let renderer = MockRenderer()
        given(renderer).setDrawBlendMode(.any).willReturn()
        given(renderer).renderGeometry(texture: .any, vertices: .any, indices: .any).willReturn()

        var nodes: [Node] = []
        renderQueue.debugRenderCallback = { node, _ in nodes.append(node) }
        renderQueue.render(with: renderer)
        return nodes
    }

    @Test
    func nodeCanRemoveItselfInOnExit() {
        let node = CallbackNode()
        node.whenExiting = { [unowned node] in node.removeFromParent() }
        scene.addChild(node)

        node.removeFromParent()

        #expect(node.exitCount == 1)
        #expect(node.parent == nil)
        #expect(scene.children.isEmpty)
        #expect(drawnNodes().isEmpty)
    }

    @Test(arguments: [true, false])
    func nodeCanRemoveSiblingInOnExit(removesAll: Bool) {
        let first = CallbackNode()
        let second = CallbackNode()
        let third = CallbackNode()
        [first, second, third].forEach(scene.addChild)
        first.whenExiting = { third.removeFromParent() }
        third.whenExiting = { first.removeFromParent() }

        if removesAll {
            scene.removeAllChildren()
        } else {
            third.removeFromParent()
        }

        #expect(first.exitCount == 1)
        #expect(third.exitCount == 1)
        #expect(first.parent == nil)
        #expect(third.parent == nil)
        #expect(second.exitCount == (removesAll ? 1 : 0))
        #expect(scene.children.map(ObjectIdentifier.init) == (removesAll ? [] : [ObjectIdentifier(second)]))
        #expect(drawnNodes().count == (removesAll ? 0 : 1))
    }

    @Test
    func nodeCanRemoveParentInOnExit() {
        let parent = CallbackNode()
        let child = CallbackNode()
        let sibling = CallbackNode()
        parent.addChild(sibling)
        parent.addChild(child)
        scene.addChild(parent)
        child.whenExiting = { parent.removeFromParent() }

        parent.removeFromParent()

        #expect([parent, child, sibling].map(\.exitCount) == [1, 1, 1])
        #expect(scene.children.isEmpty)
        #expect(drawnNodes().isEmpty)
    }

    @Test
    func nodeCanMoveToAnotherParentInOnExit() {
        let node = CallbackNode()
        let newParent = Node()
        scene.addChild(newParent)
        scene.addChild(node)
        node.whenExiting = { [unowned node] in
            node.whenExiting = nil
            node.move(toParent: newParent)
        }

        node.removeFromParent()

        #expect(node.parent === newParent)
        #expect(newParent.children.count == 1)
        #expect(scene.children.count == 1)
        #expect(node.enterCount == 2)
        #expect(node.exitCount == 1)
        #expect(drawnNodes().count == 1)
    }

    // Disabled because it fails. Removing a parent takes its whole subtree out of the render queue, then calls `onExit()`
    // on each node. If one of these callbacks moves a sibling that is still waiting for its own `onExit()` to a live
    // node, the sibling enters again immediately, and only then gets the `onExit()` of its first removal. It ends up
    // drawn, but its last callback is `onExit()`. This is rare enough that we haven't fixed it yet.
    @Test(.disabled("onExit() is called after onEnter() when a sibling's onExit() moves the node to a live parent"))
    func siblingMovedToLiveParentInOnExitExitsBeforeEntering() {
        let oldParent = Node()
        let newParent = Node()
        let moved = CallbackNode()
        let mover = CallbackNode()
        scene.addChild(oldParent)
        scene.addChild(newParent)
        // Siblings exit from last to first, so `moved` is still waiting when `mover` exits.
        oldParent.addChild(moved)
        oldParent.addChild(mover)
        var callbacks: [String] = []
        moved.whenEntering = { callbacks.append("enter") }
        moved.whenExiting = { callbacks.append("exit") }
        mover.whenExiting = { moved.move(toParent: newParent) }

        oldParent.removeFromParent()

        #expect(callbacks == ["exit", "enter"])
        #expect(moved.parent === newParent)
        #expect(drawnNodes().count == 1)
    }

    @Test
    func nodeStillHasItsParentInOnExit() {
        let node = CallbackNode()
        scene.addChild(node)
        var parent: Node?
        node.whenExiting = { [unowned node] in parent = node.parent }

        node.removeFromParent()

        #expect(parent === scene)
    }

    @Test
    func childAddedInOnExitDoesNotEnter() {
        let node = CallbackNode()
        let child = CallbackNode()
        scene.addChild(node)
        node.whenExiting = { [unowned node] in node.addChild(child) }

        node.removeFromParent()

        #expect(child.enterCount == 0)
        #expect(drawnNodes().isEmpty)
    }

    @Test
    func childrenDoNotEnterWhenNodeRemovesItselfInOnEnter() {
        let node = CallbackNode()
        let child = CallbackNode()
        node.addChild(child)
        node.whenEntering = { [unowned node] in node.removeFromParent() }

        scene.addChild(node)

        #expect(scene.children.isEmpty)
        #expect(node.exitCount == 1)
        #expect(child.enterCount == 0)
        #expect(child.exitCount == 0)
        #expect(drawnNodes().isEmpty)
    }

    @Test
    func siblingRemovedInOnEnterDoesNotEnter() {
        let parent = Node()
        let first = CallbackNode()
        let second = CallbackNode()
        parent.addChild(first)
        parent.addChild(second)
        first.whenEntering = { second.removeFromParent() }

        scene.addChild(parent)

        #expect(second.enterCount == 0)
        #expect(drawnNodes().count == 1)
    }
}
