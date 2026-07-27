import Testing
import Foundation
import SDL
@testable import Mangos2d

/// Helper function to create a mock SDL_TouchFingerEvent.
private func createMockEvent(
    fingerID: UInt64 = 1,
    timestamp: UInt64 = 1_000_000_000, // 1 second in nanoseconds
    x: Float = 0.5,
    y: Float = 0.5,
    dx: Float = 0.0,
    dy: Float = 0.0,
    pressure: Float = 1.0
) -> SDL_TouchFingerEvent {
    SDL_TouchFingerEvent(
        type: SDL_EVENT_FINGER_DOWN,
        reserved: 0,
        timestamp: timestamp,
        touchID: 0,
        fingerID: fingerID,
        x: x,
        y: y,
        dx: dx,
        dy: dy,
        pressure: pressure,
        windowID: 0
    )
}

@MainActor
struct TouchTests {

    // MARK: - Basic Properties

    @Test
    func idReturnsFingerID() {
        let event = createMockEvent(fingerID: 42)
        let touch = Touch(event: event)

        #expect(touch.id == 42)
    }

    @Test
    func timestampConvertsFromNanosecondsToSeconds() {
        // 2.5 seconds = 2,500,000,000 nanoseconds
        let event = createMockEvent(timestamp: 2_500_000_000)
        let touch = Touch(event: event)

        #expect(touch.timestamp.isApproximatelyEqual(to: 2.5))
    }

    @Test
    func forceReturnsPressure() {
        let event = createMockEvent(pressure: 0.75)
        let touch = Touch(event: event)

        #expect(touch.force.isApproximatelyEqual(to: 0.75))
    }

    // MARK: - Equality

    @Test
    func touchesWithSameTimestampAndFingerIDAreEqual() {
        let event1 = createMockEvent(fingerID: 1, timestamp: 1000)
        let event2 = createMockEvent(fingerID: 1, timestamp: 1000)
        let touch1 = Touch(event: event1)
        let touch2 = Touch(event: event2)

        #expect(touch1 == touch2)
    }

    @Test
    func touchesWithDifferentFingerIDsAreNotEqual() {
        let event1 = createMockEvent(fingerID: 1, timestamp: 1000)
        let event2 = createMockEvent(fingerID: 2, timestamp: 1000)
        let touch1 = Touch(event: event1)
        let touch2 = Touch(event: event2)

        #expect(touch1 != touch2)
    }

    @Test
    func touchesWithDifferentTimestampsAreNotEqual() {
        let event1 = createMockEvent(fingerID: 1, timestamp: 1000)
        let event2 = createMockEvent(fingerID: 1, timestamp: 2000)
        let touch1 = Touch(event: event1)
        let touch2 = Touch(event: event2)

        #expect(touch1 != touch2)
    }

    // MARK: - Hashing

    @Test
    func equalTouchesHaveSameHashValue() {
        let event1 = createMockEvent(fingerID: 5, timestamp: 5000)
        let event2 = createMockEvent(fingerID: 5, timestamp: 5000)
        let touch1 = Touch(event: event1)
        let touch2 = Touch(event: event2)

        #expect(touch1.hashValue == touch2.hashValue)
    }

    @Test
    func touchesCanBeUsedInSets() {
        let event1 = createMockEvent(fingerID: 1, timestamp: 1000)
        let event2 = createMockEvent(fingerID: 2, timestamp: 1000)
        let event3 = createMockEvent(fingerID: 1, timestamp: 1000) // Same as event1
        let touch1 = Touch(event: event1)
        let touch2 = Touch(event: event2)
        let touch3 = Touch(event: event3)

        var set = Set<Touch>()
        set.insert(touch1)
        set.insert(touch2)
        set.insert(touch3) // Should not add since it equals touch1

        #expect(set.count == 2)
    }

    // MARK: - Location

    @Test
    func locationInNilReturnsSceneCoordinates() {
        Director.shared.fullWindowSize = Size(width: 800, height: 600)
        Director.shared.viewport = .zero

        // Touch at normalized (0.5, 0.5) should be at center of window
        let event = createMockEvent(x: 0.5, y: 0.5)
        let touch = Touch(event: event)

        let location = touch.location(in: nil)

        #expect(location.x.isApproximatelyEqual(to: 400))
        #expect(location.y.isApproximatelyEqual(to: 300))
    }

    @Test
    func locationAtOriginReturnsZero() {
        Director.shared.fullWindowSize = Size(width: 800, height: 600)
        Director.shared.viewport = .zero

        let event = createMockEvent(x: 0, y: 0)
        let touch = Touch(event: event)

        let location = touch.location(in: nil)

        #expect(location.x.isApproximatelyEqual(to: 0))
        #expect(location.y.isApproximatelyEqual(to: 0))
    }

    @Test
    func locationAtMaxReturnsWindowSize() {
        Director.shared.fullWindowSize = Size(width: 800, height: 600)
        Director.shared.viewport = .zero

        let event = createMockEvent(x: 1, y: 1)
        let touch = Touch(event: event)

        let location = touch.location(in: nil)

        #expect(location.x.isApproximatelyEqual(to: 800))
        #expect(location.y.isApproximatelyEqual(to: 600))
    }

    @Test
    func locationInNodeConvertsToLocalCoordinates() {
        Director.shared.fullWindowSize = Size(width: 800, height: 600)
        Director.shared.viewport = .zero

        // Create a node at position (100, 100)
        let node = Node()
        node.position = Point(x: 100, y: 100)

        // Touch at (200, 200) in scene coords should be at (100, 100) in node's local coords
        let event = createMockEvent(x: 0.25, y: 1.0 / 3.0) // 200/800, 200/600
        let touch = Touch(event: event)

        let location = touch.location(in: node)

        #expect(location.x.isApproximatelyEqual(to: 100, absoluteTolerance: 0.01))
        #expect(location.y.isApproximatelyEqual(to: 100, absoluteTolerance: 0.01))
    }

    @Test
    func locationInScaledNodeConvertsCorrectly() {
        Director.shared.fullWindowSize = Size(width: 800, height: 600)
        Director.shared.viewport = .zero

        // Create a node scaled to 2x
        let node = Node()
        node.scale = Scale(x: 2, y: 2)

        // Touch at (200, 200) in scene coords should be at (100, 100) in node's local coords
        let event = createMockEvent(x: 0.25, y: 1.0 / 3.0) // 200/800, 200/600
        let touch = Touch(event: event)

        let location = touch.location(in: node)

        #expect(location.x.isApproximatelyEqual(to: 100, absoluteTolerance: 0.01))
        #expect(location.y.isApproximatelyEqual(to: 100, absoluteTolerance: 0.01))
    }

    // MARK: - Previous Location

    @Test
    func previousLocationInNilReturnsSceneCoordinates() {
        Director.shared.fullWindowSize = Size(width: 800, height: 600)
        Director.shared.viewport = .zero

        // Touch at (0.5, 0.5) with delta of (0.1, 0.1)
        // Previous position was (0.4, 0.4)
        let event = createMockEvent(x: 0.5, y: 0.5, dx: 0.1, dy: 0.1)
        let touch = Touch(event: event)

        let prevLocation = touch.previousLocation(in: nil)

        #expect(prevLocation.x.isApproximatelyEqual(to: 320)) // 0.4 * 800
        #expect(prevLocation.y.isApproximatelyEqual(to: 240)) // 0.4 * 600
    }

    @Test
    func previousLocationWithZeroDeltaEqualsCurrent() {
        Director.shared.fullWindowSize = Size(width: 800, height: 600)
        Director.shared.viewport = .zero

        let event = createMockEvent(x: 0.5, y: 0.5, dx: 0, dy: 0)
        let touch = Touch(event: event)

        let location = touch.location(in: nil)
        let prevLocation = touch.previousLocation(in: nil)

        #expect(prevLocation.x.isApproximatelyEqual(to: location.x))
        #expect(prevLocation.y.isApproximatelyEqual(to: location.y))
    }

    @Test
    func previousLocationInNodeConvertsToLocalCoordinates() {
        Director.shared.fullWindowSize = Size(width: 800, height: 600)
        Director.shared.viewport = .zero

        // Create a node at position (100, 100)
        let node = Node()
        node.position = Point(x: 100, y: 100)

        // Touch moved from (200, 200) to (300, 300)
        // dx = 0.125 (100/800), dy ≈ 0.167 (100/600)
        let event = createMockEvent(
            x: 0.375, // 300/800
            y: 0.5,   // 300/600
            dx: 0.125,
            dy: 1.0 / 6.0
        )
        let touch = Touch(event: event)

        let prevLocation = touch.previousLocation(in: node)

        // Previous scene location was (200, 200), in node coords that's (100, 100)
        #expect(prevLocation.x.isApproximatelyEqual(to: 100, absoluteTolerance: 0.01))
        #expect(prevLocation.y.isApproximatelyEqual(to: 100, absoluteTolerance: 0.01))
    }

    @Test
    func previousLocationWithNegativeDelta() {
        Director.shared.fullWindowSize = Size(width: 800, height: 600)
        Director.shared.viewport = .zero

        // Touch moved from (400, 300) to (320, 240)
        let event = createMockEvent(
            x: 0.4,  // 320/800
            y: 0.4,  // 240/600
            dx: -0.1,
            dy: -0.1
        )
        let touch = Touch(event: event)

        let prevLocation = touch.previousLocation(in: nil)

        #expect(prevLocation.x.isApproximatelyEqual(to: 400)) // (0.4 - (-0.1)) * 800
        #expect(prevLocation.y.isApproximatelyEqual(to: 300)) // (0.4 - (-0.1)) * 600
    }
}
