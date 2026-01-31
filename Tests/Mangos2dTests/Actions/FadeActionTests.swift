import Testing
@testable import Mangos2d
import Foundation

struct FadeActionTests {
    @MainActor
    struct FadeInTests {
        @Test func durationMatchesParameter() async throws {
            let action = Action.fadeIn(withDuration: 2.5)
            #expect(action.duration == 2.5)
        }

        @Test func fadesFromZeroToOne() async throws {
            let node = Node()
            node.alpha = 0

            let action = Action.fadeIn(withDuration: 1.0)
            node.run(action)

            node.update(deltaTime: 0.5)
            #expect(node.alpha.isApproximatelyEqual(to: 0.5))

            node.update(deltaTime: 0.5)
            #expect(node.alpha.isApproximatelyEqual(to: 1.0))
        }

        @Test func fadesFromCurrentAlphaToOne() async throws {
            let node = Node()
            node.alpha = 0.4

            let action = Action.fadeIn(withDuration: 1.0)
            node.run(action)

            node.update(deltaTime: 0.5)
            #expect(node.alpha.isApproximatelyEqual(to: 0.7)) // 0.4 + 0.5 * (1.0 - 0.4)

            node.update(deltaTime: 0.5)
            #expect(node.alpha.isApproximatelyEqual(to: 1.0))
        }

        @Test func completesInstantlyWithZeroDuration() async throws {
            let node = Node()
            node.alpha = 0

            let action = Action.fadeIn(withDuration: 0)
            node.run(action)
            node.update(deltaTime: 0.1)

            #expect(node.alpha.isApproximatelyEqual(to: 1.0))
        }
    }

    @MainActor
    struct FadeOutTests {
        @Test func durationMatchesParameter() async throws {
            let action = Action.fadeOut(withDuration: 3.0)
            #expect(action.duration == 3.0)
        }

        @Test func fadesFromOneToZero() async throws {
            let node = Node()
            node.alpha = 1.0

            let action = Action.fadeOut(withDuration: 1.0)
            node.run(action)

            node.update(deltaTime: 0.5)
            #expect(node.alpha.isApproximatelyEqual(to: 0.5))

            node.update(deltaTime: 0.5)
            #expect(node.alpha.isApproximatelyEqual(to: 0.0))
        }

        @Test func fadesFromCurrentAlphaToZero() async throws {
            let node = Node()
            node.alpha = 0.8

            let action = Action.fadeOut(withDuration: 1.0)
            node.run(action)

            node.update(deltaTime: 0.5)
            #expect(node.alpha.isApproximatelyEqual(to: 0.4)) // 0.8 + 0.5 * (0.0 - 0.8)

            node.update(deltaTime: 0.5)
            #expect(node.alpha.isApproximatelyEqual(to: 0.0))
        }

        @Test func completesInstantlyWithZeroDuration() async throws {
            let node = Node()
            node.alpha = 1.0

            let action = Action.fadeOut(withDuration: 0)
            node.run(action)
            node.update(deltaTime: 0.1)

            #expect(node.alpha.isApproximatelyEqual(to: 0.0))
        }
    }

    @MainActor
    struct FadeToTests {
        @Test func durationMatchesParameter() async throws {
            let action = Action.fadeTo(0.5, duration: 1.5)
            #expect(action.duration == 1.5)
        }

        @Test func fadesToTargetAlpha() async throws {
            let node = Node()
            node.alpha = 0.2

            let action = Action.fadeTo(0.8, duration: 1.0)
            node.run(action)

            node.update(deltaTime: 0.5)
            #expect(node.alpha.isApproximatelyEqual(to: 0.5)) // 0.2 + 0.5 * (0.8 - 0.2)

            node.update(deltaTime: 0.5)
            #expect(node.alpha.isApproximatelyEqual(to: 0.8))
        }

        @Test func canFadeDown() async throws {
            let node = Node()
            node.alpha = 1.0

            let action = Action.fadeTo(0.25, duration: 1.0)
            node.run(action)
            node.update(deltaTime: 1.0)

            #expect(node.alpha.isApproximatelyEqual(to: 0.25))
        }

        @Test func canFadeUp() async throws {
            let node = Node()
            node.alpha = 0.0

            let action = Action.fadeTo(0.75, duration: 1.0)
            node.run(action)
            node.update(deltaTime: 1.0)

            #expect(node.alpha.isApproximatelyEqual(to: 0.75))
        }
    }
}
