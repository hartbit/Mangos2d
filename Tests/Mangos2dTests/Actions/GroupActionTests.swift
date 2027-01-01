import Testing
@testable import Mangos2d

@MainActor
struct GroupActionTests {
    @Test func durationIsMaxOfChildren() async throws {
        let action = Action.group([
            .wait(forDuration: 1.0),
            .wait(forDuration: 2.0),
            .wait(forDuration: 0.5)
        ])
        #expect(action.duration == 2.0)
    }

    @Test func emptyGroupDoesNothing() async throws {
        let node = Node()
        var next = false

        #expect(Action.group([]).duration == 0)
        node.run(.sequence([.group([]), .run { next = true }]))
        node.update(deltaTime: 0.1)

        #expect(next)
    }

    @Test func runsActionsInParallel() async throws {
        let node = Node()
        var first = false
        var second = false

        let action = Action.group([
            .sequence([
                .wait(forDuration: 0.5),
                .run { first = true }
            ]),
            .sequence([
                .wait(forDuration: 1.0),
                .run { second = true }
            ])
        ])
        node.run(action)

        node.update(deltaTime: 0.6)
        #expect(first == true)
        #expect(second == false)

        node.update(deltaTime: 0.5)
        #expect(second == true)
    }

    @Test func executesZeroDurationActionsInGroup() async throws {
        let node = Node()
        var executed = false

        let action = Action.group([
            .wait(forDuration: 0.5),
            .run { executed = true }
        ])
        node.run(action)

        node.update(deltaTime: 0.1)
        #expect(executed == true)
    }

    @Test func completesWhenLongestChildCompletes() async throws {
        let node = Node()
        let action = Action.group([
            .wait(forDuration: 0.5),
            .wait(forDuration: 1.0)
        ])
        node.run(action)

        node.update(deltaTime: 0.6)
        #expect(node.hasActions())

        node.update(deltaTime: 0.5)
        #expect(!node.hasActions())
    }
}
