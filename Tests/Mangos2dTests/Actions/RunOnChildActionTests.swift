import Testing
@testable import Mangos2d
import Foundation

@MainActor
struct RunOnChildActionTests {
    @Test func durationMatchesChildActionDuration() async throws {
        let childAction = Action(TestAction(), duration: 2.5)
        let action = Action.runOnChild(withName: "target", action: childAction)

        #expect(action.duration == 2.5)
    }

    @Test func runsActionOnNamedChild() async throws {
        let parent = Node()
        let child = Node()
        child.name = "target"
        parent.addChild(child)

        var actionExecuted = false
        let childAction = Action.run { actionExecuted = true }
        let action = Action.runOnChild(withName: "target", action: childAction)

        parent.run(action)
        parent.update(deltaTime: 0.1)

        #expect(actionExecuted)
    }

    @Test func doesNothingWhenChildNotFound() async throws {
        let parent = Node()

        var actionExecuted = false
        let childAction = Action.run { actionExecuted = true }
        let action = Action.runOnChild(withName: "nonexistent", action: childAction)

        parent.run(action)
        parent.update(deltaTime: 0.1)

        #expect(!actionExecuted)
    }

    @Test func runsTimedActionOnChild() async throws {
        let parent = Node()
        let child = Node()
        child.name = "target"
        parent.addChild(child)

        var updateCount = 0
        let timedAction = Action(TestAction(onUpdate: { _ in updateCount += 1 }), duration: 0.3)
        let action = Action.runOnChild(withName: "target", action: timedAction)

        parent.run(action)
        parent.update(deltaTime: 0.1)
        parent.update(deltaTime: 0.1)
        parent.update(deltaTime: 0.1)

        #expect(updateCount == 3)
    }

    @Test func supportsRecursiveNameSearch() async throws {
        let grandparent = Node()
        let parent = Node()
        let child = Node()
        child.name = "deepChild"
        grandparent.addChild(parent)
        parent.addChild(child)

        var actionExecuted = false
        let childAction = Action.run { actionExecuted = true }
        let action = Action.runOnChild(withName: "//deepChild", action: childAction)

        grandparent.run(action)
        grandparent.update(deltaTime: 0.1)

        #expect(actionExecuted)
    }

    @Test func modifiesCorrectNode() async throws {
        let parent = Node()
        let child = Node()
        child.name = "target"
        child.position = Point(x: 0, y: 0)
        parent.addChild(child)

        let moveAction = Action.moveTo(Point(x: 100, y: 50), duration: 0.1)
        let action = Action.runOnChild(withName: "target", action: moveAction)

        parent.run(action)
        parent.update(deltaTime: 0.1)

        #expect(child.position.x.isApproximatelyEqual(to: 100))
        #expect(child.position.y.isApproximatelyEqual(to: 50))
        #expect(parent.position == .zero)
    }

    @Test func worksWithMultipleNamedChildren() async throws {
        let parent = Node()
        let child1 = Node()
        let child2 = Node()
        child1.name = "first"
        child2.name = "second"
        parent.addChild(child1)
        parent.addChild(child2)

        var firstExecuted = false
        var secondExecuted = false

        let action1 = Action.runOnChild(withName: "first", action: .run { firstExecuted = true })
        let action2 = Action.runOnChild(withName: "second", action: .run { secondExecuted = true })

        parent.run(action1)
        parent.run(action2)
        parent.update(deltaTime: 0.1)

        #expect(firstExecuted)
        #expect(secondExecuted)
    }
}
