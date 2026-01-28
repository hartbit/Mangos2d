import Testing
@testable import Mangos2d

@MainActor
struct MoveToActionTests {
    @Test func movesToTargetPosition() async throws {
        let node = Node()
        node.position = Point(x: 0, y: 0)

        let action = Action.moveTo(Point(x: 100, y: 200), duration: 1.0)
        node.run(action)

        node.update(deltaTime: 1.0)
        #expect(node.position.x == 100)
        #expect(node.position.y == 200)
    }

    @Test func interpolatesPosition() async throws {
        let node = Node()
        node.position = Point(x: 0, y: 0)

        let action = Action.moveTo(Point(x: 100, y: 100), duration: 1.0)
        node.run(action)

        node.update(deltaTime: 0.5)
        #expect(node.position.x == 50)
        #expect(node.position.y == 50)
    }

    @Test func worksWithNonZeroStart() async throws {
        let node = Node()
        node.position = Point(x: 50, y: 100)

        let action = Action.moveTo(Point(x: 150, y: 200), duration: 1.0)
        node.run(action)

        node.update(deltaTime: 0.5)
        #expect(node.position.x == 100)
        #expect(node.position.y == 150)
    }
}
