import Testing
@testable import Mangos2d

@MainActor
struct ScaleActionTests {
    // MARK: - ScaleTo

    @Test func scaleToTargetScale() async throws {
        let node = Node()
        node.scale = Scale(x: 1, y: 1)

        let action = Action.scaleTo(Scale(x: 2, y: 3), duration: 1.0)
        node.run(action)

        node.update(deltaTime: 1.0)
        #expect(node.scale.x.isApproximatelyEqual(to: 2))
        #expect(node.scale.y.isApproximatelyEqual(to: 3))
    }

    @Test func scaleToInterpolates() async throws {
        let node = Node()
        node.scale = Scale(x: 0, y: 0)

        let action = Action.scaleTo(Scale(x: 2, y: 4), duration: 1.0)
        node.run(action)

        node.update(deltaTime: 0.5)
        #expect(node.scale.x.isApproximatelyEqual(to: 1))
        #expect(node.scale.y.isApproximatelyEqual(to: 2))
    }

    @Test func scaleToWithNonIdentityStart() async throws {
        let node = Node()
        node.scale = Scale(x: 2, y: 4)

        let action = Action.scaleTo(Scale(x: 4, y: 8), duration: 1.0)
        node.run(action)

        node.update(deltaTime: 0.5)
        #expect(node.scale.x.isApproximatelyEqual(to: 3))
        #expect(node.scale.y.isApproximatelyEqual(to: 6))
    }

    @Test func scaleToUniform() async throws {
        let node = Node()
        node.scale = Scale(x: 1, y: 1)

        let action = Action.scaleTo(3.0, duration: 1.0)
        node.run(action)

        node.update(deltaTime: 1.0)
        #expect(node.scale.x.isApproximatelyEqual(to: 3))
        #expect(node.scale.y.isApproximatelyEqual(to: 3))
    }

    @Test func scaleToWorksWithZeroDuration() async throws {
        let node = Node()
        node.scale = Scale(x: 1, y: 1)

        let action = Action.scaleTo(Scale(x: 5, y: 5), duration: 0)
        node.run(action)

        node.update(deltaTime: 0.1)
        #expect(node.scale.x.isApproximatelyEqual(to: 5))
        #expect(node.scale.y.isApproximatelyEqual(to: 5))
    }

    @Test func scaleToCanScaleDown() async throws {
        let node = Node()
        node.scale = Scale(x: 4, y: 4)

        let action = Action.scaleTo(Scale(x: 1, y: 2), duration: 1.0)
        node.run(action)

        node.update(deltaTime: 1.0)
        #expect(node.scale.x.isApproximatelyEqual(to: 1))
        #expect(node.scale.y.isApproximatelyEqual(to: 2))
    }

    // MARK: - ScaleBy

    @Test func scaleByDelta() async throws {
        let node = Node()
        node.scale = Scale(x: 1, y: 1)

        let action = Action.scaleBy(Scale(x: 2, y: 3), duration: 1.0)
        node.run(action)

        node.update(deltaTime: 1.0)
        #expect(node.scale.x.isApproximatelyEqual(to: 3))
        #expect(node.scale.y.isApproximatelyEqual(to: 4))
    }

    @Test func scaleByInterpolates() async throws {
        let node = Node()
        node.scale = Scale(x: 1, y: 1)

        let action = Action.scaleBy(Scale(x: 4, y: 2), duration: 1.0)
        node.run(action)

        node.update(deltaTime: 0.5)
        #expect(node.scale.x.isApproximatelyEqual(to: 3))
        #expect(node.scale.y.isApproximatelyEqual(to: 2))
    }

    @Test func scaleByUniform() async throws {
        let node = Node()
        node.scale = Scale(x: 2, y: 2)

        let action = Action.scaleBy(1.0, duration: 1.0)
        node.run(action)

        node.update(deltaTime: 1.0)
        #expect(node.scale.x.isApproximatelyEqual(to: 3))
        #expect(node.scale.y.isApproximatelyEqual(to: 3))
    }

    @Test func scaleByNegativeDelta() async throws {
        let node = Node()
        node.scale = Scale(x: 3, y: 4)

        let action = Action.scaleBy(Scale(x: -1, y: -2), duration: 1.0)
        node.run(action)

        node.update(deltaTime: 1.0)
        #expect(node.scale.x.isApproximatelyEqual(to: 2))
        #expect(node.scale.y.isApproximatelyEqual(to: 2))
    }

    @Test func scaleByWorksWithZeroDuration() async throws {
        let node = Node()
        node.scale = Scale(x: 1, y: 1)

        let action = Action.scaleBy(Scale(x: 2, y: 2), duration: 0)
        node.run(action)

        node.update(deltaTime: 0.1)
        #expect(node.scale.x.isApproximatelyEqual(to: 3))
        #expect(node.scale.y.isApproximatelyEqual(to: 3))
    }
}
