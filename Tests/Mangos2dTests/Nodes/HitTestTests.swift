import Testing
import Foundation
@testable import Mangos2d

/// A RectNode subclass that conforms to Responder for testing hit testing.
@MainActor
private class ResponderNode: RectNode, Responder {
    var touchBeganCalled = false
    var touchMovedCalled = false
    var touchCancelledCalled = false
    var touchEndedCalled = false

    func touchBegan(_ touch: Touch) {
        touchBeganCalled = true
    }

    func touchMoved(_ touch: Touch) {
        touchMovedCalled = true
    }

    func touchCancelled(_ touch: Touch) {
        touchCancelledCalled = true
    }

    func touchEnded(_ touch: Touch) {
        touchEndedCalled = true
    }
}

@MainActor
struct HitTestTests {

    // MARK: - Basic Hit Testing

    @Test
    func returnsNilWhenNodeDoesNotConformToResponder() {
        let node = RectNode(size: Size(width: 100, height: 100))
        node.position = Point(x: 50, y: 50)
        node.anchorPoint = Point(x: 0.5, y: 0.5)
        node.isUserInteractionEnabled = true

        let result = node.hitTest(at: Point(x: 50, y: 50))

        #expect(result == nil)
    }

    @Test
    func returnsNilWhenUserInteractionIsDisabled() {
        let node = ResponderNode(size: Size(width: 100, height: 100))
        node.position = Point(x: 50, y: 50)
        node.anchorPoint = Point(x: 0.5, y: 0.5)
        node.isUserInteractionEnabled = false

        let result = node.hitTest(at: Point(x: 50, y: 50))

        #expect(result == nil)
    }

    @Test
    func returnsResponderWhenAllConditionsMet() {
        let node = ResponderNode(size: Size(width: 100, height: 100))
        node.position = Point(x: 50, y: 50)
        node.anchorPoint = Point(x: 0.5, y: 0.5)
        node.isUserInteractionEnabled = true

        let result = node.hitTest(at: Point(x: 50, y: 50))

        #expect(result === node)
    }

    // MARK: - Visibility

    @Test
    func returnsNilWhenNodeIsHidden() {
        let parent = Node()
        let node = ResponderNode(size: Size(width: 100, height: 100))
        node.position = Point(x: 50, y: 50)
        node.anchorPoint = Point(x: 0.5, y: 0.5)
        node.isUserInteractionEnabled = true
        node.isHidden = true
        parent.addChild(node)

        let result = parent.hitTest(at: Point(x: 50, y: 50))

        #expect(result == nil)
    }

    @Test
    func returnsNilWhenNodeHasZeroAlpha() {
        let parent = Node()
        let node = ResponderNode(size: Size(width: 100, height: 100))
        node.position = Point(x: 50, y: 50)
        node.anchorPoint = Point(x: 0.5, y: 0.5)
        node.isUserInteractionEnabled = true
        node.alpha = 0
        parent.addChild(node)

        let result = parent.hitTest(at: Point(x: 50, y: 50))

        #expect(result == nil)
    }

    @Test
    func returnsResponderWhenNodeHasLowButNonZeroAlpha() {
        let node = ResponderNode(size: Size(width: 100, height: 100))
        node.position = Point(x: 50, y: 50)
        node.anchorPoint = Point(x: 0.5, y: 0.5)
        node.isUserInteractionEnabled = true
        node.alpha = 0.01

        let result = node.hitTest(at: Point(x: 50, y: 50))

        #expect(result === node)
    }

    // MARK: - Child Node Traversal

    @Test
    func returnsDeepestResponderChild() {
        let root = Node()

        let child = ResponderNode(size: Size(width: 100, height: 100))
        child.name = "child"
        child.position = Point(x: 0, y: 0)
        child.anchorPoint = Point(x: 0, y: 0)
        child.isUserInteractionEnabled = true

        let grandchild = ResponderNode(size: Size(width: 50, height: 50))
        grandchild.name = "grandchild"
        grandchild.position = Point(x: 10, y: 10)
        grandchild.anchorPoint = Point(x: 0, y: 0)
        grandchild.isUserInteractionEnabled = true

        root.addChild(child)
        child.addChild(grandchild)

        // Point inside grandchild
        let result = root.hitTest(at: Point(x: 20, y: 20))

        #expect(result === grandchild)
    }

    @Test
    func returnsParentResponderWhenChildDoesNotConformToResponder() {
        let parent = ResponderNode(size: Size(width: 100, height: 100))
        parent.position = Point(x: 0, y: 0)
        parent.anchorPoint = Point(x: 0, y: 0)
        parent.isUserInteractionEnabled = true

        let child = RectNode(size: Size(width: 50, height: 50))
        child.position = Point(x: 10, y: 10)
        child.anchorPoint = Point(x: 0, y: 0)
        child.isUserInteractionEnabled = true  // This doesn't matter since it's not a Responder

        parent.addChild(child)

        // Point inside child (and parent)
        let result = parent.hitTest(at: Point(x: 20, y: 20))

        #expect(result === parent)
    }

    @Test
    func returnsParentResponderWhenChildHasUserInteractionDisabled() {
        let parent = ResponderNode(size: Size(width: 100, height: 100))
        parent.position = Point(x: 0, y: 0)
        parent.anchorPoint = Point(x: 0, y: 0)
        parent.isUserInteractionEnabled = true

        let child = ResponderNode(size: Size(width: 50, height: 50))
        child.position = Point(x: 10, y: 10)
        child.anchorPoint = Point(x: 0, y: 0)
        child.isUserInteractionEnabled = false

        parent.addChild(child)

        // Point inside child (and parent)
        let result = parent.hitTest(at: Point(x: 20, y: 20))

        #expect(result === parent)
    }

    @Test
    func skipsHiddenChildAndReturnsVisibleSibling() {
        let parent = Node()

        let visibleChild = ResponderNode(size: Size(width: 100, height: 100))
        visibleChild.name = "visible"
        visibleChild.position = Point(x: 0, y: 0)
        visibleChild.anchorPoint = Point(x: 0, y: 0)
        visibleChild.isUserInteractionEnabled = true

        let hiddenChild = ResponderNode(size: Size(width: 100, height: 100))
        hiddenChild.name = "hidden"
        hiddenChild.position = Point(x: 0, y: 0)
        hiddenChild.anchorPoint = Point(x: 0, y: 0)
        hiddenChild.isUserInteractionEnabled = true
        hiddenChild.isHidden = true

        parent.addChild(visibleChild)
        parent.addChild(hiddenChild)

        let result = parent.hitTest(at: Point(x: 50, y: 50))

        #expect(result === visibleChild)
    }

    @Test
    func skipsZeroAlphaChildAndReturnsVisibleSibling() {
        let parent = Node()

        let visibleChild = ResponderNode(size: Size(width: 100, height: 100))
        visibleChild.name = "visible"
        visibleChild.position = Point(x: 0, y: 0)
        visibleChild.anchorPoint = Point(x: 0, y: 0)
        visibleChild.isUserInteractionEnabled = true

        let transparentChild = ResponderNode(size: Size(width: 100, height: 100))
        transparentChild.name = "transparent"
        transparentChild.position = Point(x: 0, y: 0)
        transparentChild.anchorPoint = Point(x: 0, y: 0)
        transparentChild.isUserInteractionEnabled = true
        transparentChild.alpha = 0

        parent.addChild(visibleChild)
        parent.addChild(transparentChild)

        let result = parent.hitTest(at: Point(x: 50, y: 50))

        #expect(result === visibleChild)
    }

    // MARK: - Sibling Order (Reverse Drawing Order)

    @Test
    func prefersLaterSiblingsWhenOverlapping() {
        let parent = Node()

        let child1 = ResponderNode(size: Size(width: 100, height: 100))
        child1.name = "child1"
        child1.position = Point(x: 0, y: 0)
        child1.anchorPoint = Point(x: 0, y: 0)
        child1.isUserInteractionEnabled = true

        let child2 = ResponderNode(size: Size(width: 100, height: 100))
        child2.name = "child2"
        child2.position = Point(x: 0, y: 0)
        child2.anchorPoint = Point(x: 0, y: 0)
        child2.isUserInteractionEnabled = true

        parent.addChild(child1)
        parent.addChild(child2)

        // Both children overlap at this point, should return child2 (added later, rendered on top)
        let result = parent.hitTest(at: Point(x: 50, y: 50))

        #expect(result === child2)
    }

    @Test
    func returnsEarlierSiblingWhenLaterSiblingDoesNotContainPoint() {
        let parent = Node()

        let child1 = ResponderNode(size: Size(width: 100, height: 100))
        child1.name = "child1"
        child1.position = Point(x: 0, y: 0)
        child1.anchorPoint = Point(x: 0, y: 0)
        child1.isUserInteractionEnabled = true

        let child2 = ResponderNode(size: Size(width: 50, height: 50))
        child2.name = "child2"
        child2.position = Point(x: 200, y: 200)
        child2.anchorPoint = Point(x: 0, y: 0)
        child2.isUserInteractionEnabled = true

        parent.addChild(child1)
        parent.addChild(child2)

        // Point only in child1
        let result = parent.hitTest(at: Point(x: 50, y: 50))

        #expect(result === child1)
    }

    @Test
    func returnsEarlierSiblingWhenLaterSiblingIsNotInteractive() {
        let parent = Node()

        let child1 = ResponderNode(size: Size(width: 100, height: 100))
        child1.name = "child1"
        child1.position = Point(x: 0, y: 0)
        child1.anchorPoint = Point(x: 0, y: 0)
        child1.isUserInteractionEnabled = true

        let child2 = ResponderNode(size: Size(width: 100, height: 100))
        child2.name = "child2"
        child2.position = Point(x: 0, y: 0)
        child2.anchorPoint = Point(x: 0, y: 0)
        child2.isUserInteractionEnabled = false

        parent.addChild(child1)
        parent.addChild(child2)

        // Both overlap but child2 is not interactive
        let result = parent.hitTest(at: Point(x: 50, y: 50))

        #expect(result === child1)
    }

    // MARK: - Coordinate Conversion

    @Test
    func correctlyConvertsCoordinatesForNestedNodes() {
        let root = Node()

        let child = ResponderNode(size: Size(width: 200, height: 200))
        child.position = Point(x: 100, y: 100)
        child.anchorPoint = Point(x: 0, y: 0)
        child.isUserInteractionEnabled = true

        let grandchild = ResponderNode(size: Size(width: 50, height: 50))
        grandchild.position = Point(x: 0, y: 0)  // At origin of child's coordinate space
        grandchild.anchorPoint = Point(x: 0, y: 0)
        grandchild.isUserInteractionEnabled = true

        root.addChild(child)
        child.addChild(grandchild)

        // Point in root coordinates that maps to grandchild
        // grandchild is at (100, 100) to (150, 150) in root coords
        let result = root.hitTest(at: Point(x: 110, y: 110))

        #expect(result === grandchild)
    }

    @Test
    func findsChildAtOrigin() {
        let root = Node()

        let child = ResponderNode(size: Size(width: 100, height: 100))
        child.position = Point(x: 0, y: 0)
        child.anchorPoint = Point(x: 0, y: 0)
        child.isUserInteractionEnabled = true

        root.addChild(child)

        // Child spans (0, 0) to (100, 100) in root coords
        let result = root.hitTest(at: Point(x: 50, y: 50))

        #expect(result === child)
    }

    @Test
    func returnsNilWhenPointOutsideChildBounds() {
        let root = Node()

        let child = ResponderNode(size: Size(width: 100, height: 100))
        child.position = Point(x: 0, y: 0)
        child.anchorPoint = Point(x: 0, y: 0)
        child.isUserInteractionEnabled = true

        root.addChild(child)

        // Point at (150, 150) is outside child which spans (0, 0) to (100, 100)
        let result = root.hitTest(at: Point(x: 150, y: 150))

        #expect(result == nil)
    }

    // MARK: - Edge Cases

    @Test
    func returnsNilForEmptyNodeHierarchy() {
        let root = Node()

        let result = root.hitTest(at: Point(x: 50, y: 50))

        #expect(result == nil)
    }

    @Test
    func returnsNilWhenNoResponderInHierarchy() {
        let root = Node()

        let child = RectNode(size: Size(width: 100, height: 100))
        child.position = Point(x: 0, y: 0)
        child.anchorPoint = Point(x: 0, y: 0)
        child.isUserInteractionEnabled = true

        root.addChild(child)

        let result = root.hitTest(at: Point(x: 50, y: 50))

        #expect(result == nil)
    }

    @Test
    func handlesDeepNesting() {
        var current: Node = Node()
        let root = current

        // Create a chain of 10 nested nodes
        for i in 0..<10 {
            let next: Node
            if i == 9 {
                // Only the deepest is a responder
                let responder = ResponderNode(size: Size(width: 100, height: 100))
                responder.isUserInteractionEnabled = true
                next = responder
            } else {
                next = Node()
            }
            next.position = Point(x: 10, y: 10)
            current.addChild(next)
            current = next
        }

        // The deepest responder is at position (90, 90) from root
        let result = root.hitTest(at: Point(x: 95, y: 95))

        #expect(result === current)
    }

    @Test
    func pointOnEdgeOfFrameIsInside() {
        let node = ResponderNode(size: Size(width: 100, height: 100))
        node.position = Point(x: 0, y: 0)
        node.anchorPoint = Point(x: 0, y: 0)
        node.isUserInteractionEnabled = true

        // Test corner point (0, 0)
        let result = node.hitTest(at: Point(x: 0, y: 0))

        #expect(result === node)
    }

    @Test
    func returnsChildNotParentWhenPointInChildExtendingBeyondParent() {
        // Parent is 50x50 at origin
        let parent = ResponderNode(size: Size(width: 50, height: 50))
        parent.position = Point(x: 0, y: 0)
        parent.anchorPoint = Point(x: 0, y: 0)
        parent.isUserInteractionEnabled = true

        // Child is 100x100, extending beyond parent's bounds
        let child = ResponderNode(size: Size(width: 100, height: 100))
        child.position = Point(x: 0, y: 0)
        child.anchorPoint = Point(x: 0, y: 0)
        child.isUserInteractionEnabled = true

        parent.addChild(child)

        // Point (60, 60) is in child's frame (0-100, 0-100) but outside parent's frame (0-50, 0-50)
        // Should return child, not parent
        let result = parent.hitTest(at: Point(x: 60, y: 60))

        #expect(result === child)
    }

    @Test
    func returnsParentWhenPointInChildExtendingBeyondParentButChildNotInteractive() {
        // Parent is 50x50 at origin
        let parent = ResponderNode(size: Size(width: 50, height: 50))
        parent.position = Point(x: 0, y: 0)
        parent.anchorPoint = Point(x: 0, y: 0)
        parent.isUserInteractionEnabled = true

        // Child is 100x100, extending beyond parent's bounds, but NOT interactive
        let child = ResponderNode(size: Size(width: 100, height: 100))
        child.position = Point(x: 0, y: 0)
        child.anchorPoint = Point(x: 0, y: 0)
        child.isUserInteractionEnabled = false

        parent.addChild(child)

        // Point (60, 60) is in child's frame but outside parent's own frame.
        // Child is not interactive, but parent claims the hit because the point
        // is within parent's accumulated frame (which includes the child).
        let result = parent.hitTest(at: Point(x: 60, y: 60))

        #expect(result === parent)
    }
}
