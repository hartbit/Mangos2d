import Testing
@testable import Mangos2d

@MainActor
struct AccelerateActionTests {
    // MARK: - Duration

    @Test("An uncapped fall from rest covers 4x the distance in 2x the time")
    func durationGrowsWithSquareRootOfDistance() async throws {
        let short = Action.accelerateBy(Point(x: 0, y: 100), acceleration: 200)
        let long = Action.accelerateBy(Point(x: 0, y: 400), acceleration: 200)

        // distance = ½at² ⟹ t = √(2d/a)
        #expect(short.duration.isApproximatelyEqual(to: 1.0))
        #expect(long.duration.isApproximatelyEqual(to: 2.0))
    }

    @Test("Duration accounts for the diagonal distance travelled")
    func durationUsesVectorLength() async throws {
        let action = Action.accelerateBy(Point(x: 30, y: 40), acceleration: 100)

        // length = 50 ⟹ t = √(2 × 50 / 100)
        #expect(action.duration.isApproximatelyEqual(to: 1.0))
    }

    @Test("Capping the speed makes the tail of a long move linear in distance")
    func durationIsLinearOnceCapped() async throws {
        // Reaches 100 pt/s after 1 s and 50 pt, then coasts.
        let ramped = Action.accelerateBy(Point(x: 0, y: 50), acceleration: 100, maxSpeed: 100)
        let capped = Action.accelerateBy(Point(x: 0, y: 250), acceleration: 100, maxSpeed: 100)

        #expect(ramped.duration.isApproximatelyEqual(to: 1.0))
        #expect(capped.duration.isApproximatelyEqual(to: 3.0)) // 1 s ramp + 200 pt at 100 pt/s
    }

    @Test("An initial speed with no acceleration moves at a constant rate")
    func constantSpeedWithoutAcceleration() async throws {
        let action = Action.accelerateBy(Point(x: 0, y: 100), acceleration: 0, initialSpeed: 50)

        #expect(action.duration.isApproximatelyEqual(to: 2.0))
    }

    @Test("accelerationDuration matches the action it describes")
    func durationHelperMatchesAction() async throws {
        let action = Action.accelerateBy(Point(x: 0, y: 250), acceleration: 100, maxSpeed: 100, initialSpeed: 20)
        let duration = Action.accelerationDuration(
            distance: 250,
            acceleration: 100,
            maxSpeed: 100,
            initialSpeed: 20
        )

        #expect(duration.isApproximatelyEqual(to: action.duration))
    }

    // MARK: - Motion

    @Test("A node starting from rest covers a quarter of the distance at half the duration")
    func accelerationStartsFromRest() async throws {
        let node = Node()
        let action = Action.accelerateBy(Point(x: 0, y: 100), acceleration: 200)
        node.run(action)

        // s(t) = ½at² so s(T/2) = ¼d.
        node.update(deltaTime: action.duration / 2)
        #expect(node.position.y.isApproximatelyEqual(to: 25))
    }

    @Test("A node lands exactly on its target")
    func arrivesAtTarget() async throws {
        let node = Node()
        node.position = Point(x: 10, y: 20)
        let action = Action.accelerateTo(
            Point(x: 10, y: 120),
            from: Point(x: 10, y: 20),
            acceleration: 200
        )
        node.run(action)

        node.update(deltaTime: action.duration)
        #expect(node.position.x.isApproximatelyEqual(to: 10))
        #expect(node.position.y.isApproximatelyEqual(to: 120))
    }

    @Test("Overshooting the duration does not push a node past its target")
    func doesNotOvershoot() async throws {
        let node = Node()
        let action = Action.accelerateBy(Point(x: 0, y: 100), acceleration: 200)
        node.run(action)

        node.update(deltaTime: action.duration * 2)
        #expect(node.position.y.isApproximatelyEqual(to: 100))
    }

    @Test("A node coasts at a constant rate once it reaches the maximum speed")
    func coastsAtMaximumSpeed() async throws {
        let node = Node()
        // Ramps to 100 pt/s over the first 50 pt, then coasts for 200 pt.
        let action = Action.accelerateBy(Point(x: 0, y: 250), acceleration: 100, maxSpeed: 100)
        node.run(action)

        node.update(deltaTime: 1.0)
        #expect(node.position.y.isApproximatelyEqual(to: 50))

        node.update(deltaTime: 1.0)
        #expect(node.position.y.isApproximatelyEqual(to: 150))

        node.update(deltaTime: 1.0)
        #expect(node.position.y.isApproximatelyEqual(to: 250))
    }

    @Test("Nodes sharing an acceleration stay in lockstep whatever the distance each travels")
    func sharedAccelerationKeepsNodesInLockstep() async throws {
        let near = Node()
        let far = Node()
        near.run(Action.accelerateBy(Point(x: 0, y: 100), acceleration: 200))
        far.run(Action.accelerateBy(Point(x: 0, y: 400), acceleration: 200))

        // The near node arrives at 1 s, so both are still accelerating at 0.5 s.
        near.update(deltaTime: 0.5)
        far.update(deltaTime: 0.5)
        #expect(near.position.y.isApproximatelyEqual(to: far.position.y))

        // Past that the near node has landed while the far one keeps going.
        near.update(deltaTime: 0.6)
        far.update(deltaTime: 0.6)
        #expect(near.position.y.isApproximatelyEqual(to: 100))
        #expect(far.position.y > 100)
    }

    @Test("An initial speed shows up as immediate movement")
    func initialSpeedMovesImmediately() async throws {
        let node = Node()
        let action = Action.accelerateBy(Point(x: 0, y: 100), acceleration: 100, initialSpeed: 50)
        node.run(action)

        // s(0.1) = 50 × 0.1 + ½ × 100 × 0.1²
        node.update(deltaTime: 0.1)
        #expect(node.position.y.isApproximatelyEqual(to: 5.5))
    }

    @Test("An initial speed above the cap is clamped to it")
    func initialSpeedIsClampedToMaximum() async throws {
        let action = Action.accelerateBy(
            Point(x: 0, y: 100),
            acceleration: 100,
            maxSpeed: 50,
            initialSpeed: 500
        )

        #expect(action.duration.isApproximatelyEqual(to: 2.0))
    }

    // MARK: - Resuming an Interrupted Move

    @Test("The speed reached after a move follows v² = v₀² + 2ad")
    func speedFollowsKinematics() async throws {
        // v = √(2 × 200 × 100) = 200
        #expect(Action.accelerationSpeed(distance: 100, acceleration: 200).isApproximatelyEqual(to: 200))
        #expect(Action.accelerationSpeed(distance: 0, acceleration: 200, initialSpeed: 30).isApproximatelyEqual(to: 30))
    }

    @Test("The speed reached after a move is capped at the maximum")
    func speedIsCappedAtMaximum() async throws {
        let speed = Action.accelerationSpeed(distance: 1000, acceleration: 200, maxSpeed: 100)

        #expect(speed.isApproximatelyEqual(to: 100))
    }

    @Test("Resuming at the speed reached costs the same total time as one unbroken move")
    func resumingPreservesTotalDuration() async throws {
        let whole = Action.accelerateBy(Point(x: 0, y: 400), acceleration: 200, maxSpeed: 250)

        let firstHalf = Action.accelerateBy(Point(x: 0, y: 150), acceleration: 200, maxSpeed: 250)
        let handoverSpeed = Action.accelerationSpeed(distance: 150, acceleration: 200, maxSpeed: 250)
        let secondHalf = Action.accelerateBy(
            Point(x: 0, y: 250),
            acceleration: 200,
            maxSpeed: 250,
            initialSpeed: handoverSpeed
        )

        #expect((firstHalf.duration + secondHalf.duration).isApproximatelyEqual(to: whole.duration))
    }

    @Test("Resuming at the speed reached traces the same path as one unbroken move")
    func resumingPreservesTrajectory() async throws {
        let unbroken = Node()
        unbroken.run(Action.accelerateBy(Point(x: 0, y: 400), acceleration: 200))

        let interrupted = Node()
        let firstLeg = Action.accelerateBy(Point(x: 0, y: 150), acceleration: 200)
        let handoverSpeed = Action.accelerationSpeed(distance: 150, acceleration: 200)
        interrupted.run(.sequence([
            firstLeg,
            .accelerateBy(Point(x: 0, y: 250), acceleration: 200, initialSpeed: handoverSpeed),
        ]))

        // Sample either side of the handover, which happens partway through the second step.
        for _ in 0..<8 {
            unbroken.update(deltaTime: 0.2)
            interrupted.update(deltaTime: 0.2)
            #expect(unbroken.position.y.isApproximatelyEqual(to: interrupted.position.y, absoluteTolerance: 0.001))
        }
    }

    @Test("Resuming from rest instead visibly lags an unbroken move")
    func resumingFromRestLagsBehind() async throws {
        let unbroken = Node()
        unbroken.run(Action.accelerateBy(Point(x: 0, y: 400), acceleration: 200))

        let restarted = Node()
        restarted.run(.sequence([
            .accelerateBy(Point(x: 0, y: 150), acceleration: 200),
            .accelerateBy(Point(x: 0, y: 250), acceleration: 200),
        ]))

        unbroken.update(deltaTime: 1.5)
        restarted.update(deltaTime: 1.5)
        #expect(restarted.position.y < unbroken.position.y)
    }

    // MARK: - Degenerate Cases

    @Test("A zero distance resolves immediately")
    func zeroDistanceIsInstant() async throws {
        let node = Node()
        node.position = Point(x: 5, y: 5)
        let action = Action.accelerateBy(.zero, acceleration: 200)
        node.run(action)

        #expect(action.duration == 0)
        node.update(deltaTime: 0.1)
        #expect(node.position.x.isApproximatelyEqual(to: 5))
        #expect(node.position.y.isApproximatelyEqual(to: 5))
    }

    @Test("An infinite acceleration snaps a node to its target")
    func infiniteAccelerationIsInstant() async throws {
        let node = Node()
        let action = Action.accelerateTo(Point(x: 0, y: 100), from: .zero, acceleration: .infinity)
        node.run(action)

        #expect(action.duration == 0)
        node.update(deltaTime: 0.1)
        #expect(node.position.y.isApproximatelyEqual(to: 100))
    }

    @Test("A node that would never move snaps to its target instead of stalling")
    func noMotionIsInstant() async throws {
        let node = Node()
        let action = Action.accelerateTo(Point(x: 0, y: 100), from: .zero, acceleration: 0)
        node.run(action)

        #expect(action.duration == 0)
        node.update(deltaTime: 0.1)
        #expect(node.position.y.isApproximatelyEqual(to: 100))
    }

    @Test("A stale origin skews the pacing but not the destination")
    func staleOriginStillLandsOnTarget() async throws {
        let node = Node()
        node.position = Point(x: 0, y: 50)
        // Solved for a 100 pt drop, but the node only has 50 pt left to travel.
        let action = Action.accelerateTo(Point(x: 0, y: 150), from: .zero, acceleration: 200)
        node.run(action)

        node.update(deltaTime: action.duration)
        #expect(node.position.y.isApproximatelyEqual(to: 150))
    }

    // MARK: - Composition

    @Test("A sequence advances on the derived durations")
    func worksInsideSequence() async throws {
        let node = Node()
        let first = Action.accelerateBy(Point(x: 0, y: 100), acceleration: 200)
        let second = Action.accelerateBy(Point(x: 100, y: 0), acceleration: 200)
        let sequence = Action.sequence([first, second])
        node.run(sequence)

        #expect(sequence.duration.isApproximatelyEqual(to: 2.0))

        node.update(deltaTime: 1.0)
        #expect(node.position.y.isApproximatelyEqual(to: 100))
        #expect(node.position.x.isApproximatelyEqual(to: 0))

        node.update(deltaTime: 1.0)
        #expect(node.position.x.isApproximatelyEqual(to: 100))
    }
}
