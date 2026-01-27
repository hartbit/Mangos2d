import Testing
@testable import Mangos2d
import Foundation

@MainActor
struct WaitActionTests {
    @Test func hasSpecifiedDuration() async throws {
        let action = Action.wait(forDuration: 2.5)
        #expect(action.duration == 2.5)
    }

    @Test func completesAfterDuration() async throws {
        let node = Node()
        node.run(Action.wait(forDuration: 0.5), withKey: "wait")

        node.update(deltaTime: 0.3)
        #expect(node.hasActions())

        node.update(deltaTime: 0.3)
        #expect(!node.hasActions())
    }

    @Test func worksInSequenceWithRunAction() async throws {
        let node = Node()
        var executed = false

        let sequence = Action.sequence([
            Action.wait(forDuration: 0.5),
            Action.run { executed = true }
        ])
        node.run(sequence)

        node.update(deltaTime: 0.3)
        #expect(!executed)

        node.update(deltaTime: 0.3)
        #expect(executed)
    }
}
