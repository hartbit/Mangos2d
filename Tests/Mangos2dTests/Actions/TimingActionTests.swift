import Testing
@testable import Mangos2d
import Foundation

struct TimingActionTests {
    @MainActor
    struct CubicBezierTests {
        @Test func durationMatchesChildAction() async throws {
            let childAction = Action(TestAction(), duration: 2.5)
            let action = Action.cubicBezier(x1: 0.25, y1: 0.1, x2: 0.25, y2: 1, action: childAction)

            #expect(action.duration == 2.5)
        }

        @Test func linearBezierProducesLinearProgress() async throws {
            // Linear bezier: control points at (0, 0) and (1, 1)
            let node = Node()
            node.position = Point(x: 0, y: 0)

            let moveAction = Action.moveTo(Point(x: 100, y: 0), duration: 1.0)
            let action = Action.cubicBezier(x1: 0, y1: 0, x2: 1, y2: 1, action: moveAction)

            node.run(action)

            node.update(deltaTime: 0.5)
            #expect(node.position.x.isApproximatelyEqual(to: 50, absoluteTolerance: 1))

            node.update(deltaTime: 0.5)
            #expect(node.position.x.isApproximatelyEqual(to: 100, absoluteTolerance: 1))
        }

        @Test func easeOutStartsFasterThanLinear() async throws {
            let node = Node()
            node.position = Point(x: 0, y: 0)

            // ease-out: (0, 0, 0.58, 1) - starts fast, ends slow
            let moveAction = Action.moveTo(Point(x: 100, y: 0), duration: 1.0)
            let action = Action.easeOut(moveAction)

            node.run(action)
            node.update(deltaTime: 0.25)

            // At 25% time with ease-out, position should be > 25 (faster start)
            #expect(node.position.x > 25)
        }

        @Test func easeInStartsSlowerThanLinear() async throws {
            let node = Node()
            node.position = Point(x: 0, y: 0)

            // ease-in: (0.42, 0, 1, 1) - starts slow, ends fast
            let moveAction = Action.moveTo(Point(x: 100, y: 0), duration: 1.0)
            let action = Action.easeIn(moveAction)

            node.run(action)
            node.update(deltaTime: 0.25)

            // At 25% time with ease-in, position should be < 25 (slower start)
            #expect(node.position.x < 25)
        }

        @Test func completesAtFullDuration() async throws {
            let node = Node()
            node.position = Point(x: 0, y: 0)

            let moveAction = Action.moveTo(Point(x: 100, y: 0), duration: 1.0)
            let action = Action.ease(moveAction)

            node.run(action)
            node.update(deltaTime: 1.0)

            #expect(node.position.x.isApproximatelyEqual(to: 100, absoluteTolerance: 1))
        }

        @Test func worksWithZeroDuration() async throws {
            let node = Node()
            node.position = Point(x: 0, y: 0)

            let moveAction = Action.moveTo(Point(x: 100, y: 0), duration: 0)
            let action = Action.ease(moveAction)

            node.run(action)
            node.update(deltaTime: 0.1)

            #expect(node.position.x.isApproximatelyEqual(to: 100, absoluteTolerance: 1))
        }
    }

    @MainActor
    struct EaseTests {
        @Test func easeHasCorrectControlPoints() async throws {
            // ease: (0.25, 0.1, 0.25, 1)
            // This curve starts slightly slow, accelerates, then decelerates
            let node = Node()
            node.position = Point(x: 0, y: 0)

            let moveAction = Action.moveTo(Point(x: 100, y: 0), duration: 1.0)
            let action = Action.ease(moveAction)

            node.run(action)

            // At halfway, ease should be close to but slightly different from 50
            node.update(deltaTime: 0.5)
            let midPosition = node.position.x

            node.update(deltaTime: 0.5)
            #expect(node.position.x.isApproximatelyEqual(to: 100, absoluteTolerance: 1))

            // The ease curve accelerates then decelerates, so at t=0.5 it's past 50%
            // due to the y2=1 control point pushing progress higher in the middle
            #expect(midPosition > 50 && midPosition < 90)
        }
    }

    @MainActor
    struct EaseInOutTests {
        @Test func easeInOutIsSymmetric() async throws {
            let node = Node()
            node.position = Point(x: 0, y: 0)

            let moveAction = Action.moveTo(Point(x: 100, y: 0), duration: 1.0)
            let action = Action.easeInOut(moveAction)

            node.run(action)

            // At 50% time, ease-in-out should be at approximately 50% progress
            node.update(deltaTime: 0.5)
            #expect(node.position.x.isApproximatelyEqual(to: 50, absoluteTolerance: 5))
        }

        @Test func easeInOutSlowsAtEnds() async throws {
            let node = Node()
            node.position = Point(x: 0, y: 0)

            let moveAction = Action.moveTo(Point(x: 100, y: 0), duration: 1.0)
            let action = Action.easeInOut(moveAction)

            node.run(action)

            // At 25% time, should be less than 25% progress (slow start)
            node.update(deltaTime: 0.25)
            let quarterPosition = node.position.x
            #expect(quarterPosition < 25)

            // At 75% time, should be more than 75% progress (slow end means we're ahead)
            node.update(deltaTime: 0.5)
            let threeQuarterPosition = node.position.x
            #expect(threeQuarterPosition > 75)
        }
    }

    @MainActor
    struct MultipleUpdatesTests {
        @Test func accumulatesProgressCorrectly() async throws {
            let node = Node()
            node.position = Point(x: 0, y: 0)

            let moveAction = Action.moveTo(Point(x: 100, y: 0), duration: 1.0)
            let action = Action.easeOut(moveAction)

            node.run(action)

            // Update in small increments
            for _ in 0..<10 {
                node.update(deltaTime: 0.1)
            }

            #expect(node.position.x.isApproximatelyEqual(to: 100, absoluteTolerance: 1))
        }

        @Test func handlesOvershotTime() async throws {
            let node = Node()
            node.position = Point(x: 0, y: 0)

            let moveAction = Action.moveTo(Point(x: 100, y: 0), duration: 1.0)
            let action = Action.ease(moveAction)

            node.run(action)
            node.update(deltaTime: 2.0) // Double the duration

            #expect(node.position.x.isApproximatelyEqual(to: 100, absoluteTolerance: 1))
        }
    }
}
