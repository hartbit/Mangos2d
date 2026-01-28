import Testing
@testable import Mangos2d

@MainActor
struct RepeatForeverActionTests {
    @Test func hasInfiniteDuration() async throws {
        let action = Action.repeatForever(.wait(forDuration: 1.0))
        #expect(action.duration == .infinity)
    }

    @Test func repeatsChildAction() async throws {
        let node = Node()
        var count = 0
        let action = Action.repeatForever(
            .sequence([
                .wait(forDuration: 0.5),
                .run { count += 1 }
            ])
        )
        node.run(action)

        node.update(deltaTime: 0.6)
        #expect(count == 1)

        node.update(deltaTime: 0.5)
        #expect(count == 2)

        node.update(deltaTime: 0.5)
        #expect(count == 3)
    }

    @Test func neverCompletes() async throws {
        let node = Node()
        let action = Action.repeatForever(.wait(forDuration: 0.1))
        node.run(action)

        node.update(deltaTime: 100)
        #expect(node.hasActions())
    }
}
