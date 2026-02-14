import Testing
@testable import Mangos2d

@MainActor
struct MoveActionTests {
    // MARK: - MoveBy

    @Test func movesByDelta() async throws {
        let node = Node()
        node.position = Point(x: 100, y: 100)

        let action = Action.moveBy(Point(x: 50, y: -30), duration: 1.0)
        node.run(action)

        node.update(deltaTime: 1.0)
        #expect(node.position.x == 150)
        #expect(node.position.y == 70)
    }

    @Test func moveByInterpolatesMovement() async throws {
        let node = Node()
        node.position = Point(x: 0, y: 0)

        let action = Action.moveBy(x: 100, y: 200, duration: 1.0)
        node.run(action)

        node.update(deltaTime: 0.5)
        #expect(node.position.x == 50)
        #expect(node.position.y == 100)
    }

    @Test func moveByWorksWithZeroDuration() async throws {
        let node = Node()
        node.position = Point(x: 10, y: 20)

        let action = Action.moveBy(x: 5, y: 5, duration: 0)
        node.run(action)

        node.update(deltaTime: 0.1)
        #expect(node.position.x == 15)
        #expect(node.position.y == 25)
    }

    // MARK: - MoveTo

    @Test func movesToTargetPosition() async throws {
        let node = Node()
        node.position = Point(x: 0, y: 0)

        let action = Action.moveTo(Point(x: 100, y: 200), duration: 1.0)
        node.run(action)

        node.update(deltaTime: 1.0)
        #expect(node.position.x == 100)
        #expect(node.position.y == 200)
    }

    @Test func moveToInterpolatesPosition() async throws {
        let node = Node()
        node.position = Point(x: 0, y: 0)

        let action = Action.moveTo(Point(x: 100, y: 100), duration: 1.0)
        node.run(action)

        node.update(deltaTime: 0.5)
        #expect(node.position.x == 50)
        #expect(node.position.y == 50)
    }

    @Test func moveToWorksWithNonZeroStart() async throws {
        let node = Node()
        node.position = Point(x: 50, y: 100)

        let action = Action.moveTo(Point(x: 150, y: 200), duration: 1.0)
        node.run(action)

        node.update(deltaTime: 0.5)
        #expect(node.position.x == 100)
        #expect(node.position.y == 150)
    }
}
