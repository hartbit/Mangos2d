import Foundation

private struct AccelerateActionContext: ActionContext {
    let startPosition: Point
    let delta: Point
    var elapsedTime: TimeInterval
}

/// The solved kinematics of a move under constant acceleration, capped at a terminal speed.
///
/// A node starts at `initialSpeed`, gains `acceleration` points per second squared until it hits
/// `maxSpeed`, then coasts. Solving the motion up front is what lets the action report a `duration`
/// derived from the distance rather than taking one as input.
private struct AccelerationSolution {
    let distance: Double
    let acceleration: Double
    let maxSpeed: Double
    let initialSpeed: Double

    /// The time needed to cover `distance`.
    let duration: TimeInterval

    /// The time at which `maxSpeed` is reached, or `.infinity` when the move ends before it is.
    private let rampDuration: TimeInterval

    /// The distance covered while accelerating up to `maxSpeed`.
    private let rampDistance: Double

    init(distance: Double, acceleration: Double, maxSpeed: Double, initialSpeed: Double) {
        let distance = max(distance, 0)
        let acceleration = max(acceleration, 0)
        let maxSpeed = max(maxSpeed, 0)
        let initialSpeed = min(max(initialSpeed, 0), maxSpeed)

        self.distance = distance
        self.acceleration = acceleration
        self.maxSpeed = maxSpeed
        self.initialSpeed = initialSpeed

        // Degenerate cases all collapse to an instant move: nothing to travel, an infinite
        // acceleration, a node pinned at zero speed, or a node that never starts moving.
        guard distance > 0, acceleration.isFinite, maxSpeed > 0, acceleration > 0 || initialSpeed > 0 else {
            self.duration = 0
            self.rampDuration = 0
            self.rampDistance = 0
            return
        }

        guard acceleration > 0 else {
            // Constant speed, already clamped to `maxSpeed`.
            self.duration = distance / initialSpeed
            self.rampDuration = .infinity
            self.rampDistance = 0
            return
        }

        let rampDuration = (maxSpeed - initialSpeed) / acceleration
        let rampDistance = (maxSpeed * maxSpeed - initialSpeed * initialSpeed) / (2 * acceleration)

        if distance <= rampDistance {
            // Still accelerating when it arrives: solve ½at² + v₀t = distance for t. Reporting an
            // infinite ramp keeps `progress(at:)` on the accelerating branch for the whole move.
            self.duration = (-initialSpeed + (initialSpeed * initialSpeed + 2 * acceleration * distance).squareRoot()) / acceleration
            self.rampDuration = .infinity
            self.rampDistance = distance
        } else {
            self.duration = rampDuration + (distance - rampDistance) / maxSpeed
            self.rampDuration = rampDuration
            self.rampDistance = rampDistance
        }
    }

    /// The speed reached once the whole `distance` has been covered.
    ///
    /// From `v² = v₀² + 2ad`, capped the same way the motion is.
    var finalSpeed: Double {
        guard distance > 0 else { return initialSpeed }
        return min((initialSpeed * initialSpeed + 2 * acceleration * distance).squareRoot(), maxSpeed)
    }

    /// The fraction of `distance` covered at `time`.
    func progress(at time: TimeInterval) -> Double {
        guard duration > 0 else { return 1 }
        guard time > 0 else { return 0 }
        guard time < duration else { return 1 }

        let travelled = time <= rampDuration
            ? initialSpeed * time + 0.5 * acceleration * time * time
            : rampDistance + maxSpeed * (time - rampDuration)

        return min(travelled / distance, 1)
    }
}

private struct AccelerateAction: TypedAction {
    typealias ContextType = AccelerateActionContext

    enum Mode {
        case by(Point)
        case to(Point)
    }

    let mode: Mode
    let solution: AccelerationSolution

    func start(with node: Node) -> AccelerateActionContext {
        let delta: Point
        switch mode {
        case .by(let d):
            delta = d
        case .to(let target):
            delta = target - node.position
        }
        return AccelerateActionContext(startPosition: node.position, delta: delta, elapsedTime: 0)
    }

    func update(node: Node, context: inout AccelerateActionContext, deltaTime: TimeInterval) {
        context.elapsedTime += deltaTime
        node.position = context.startPosition + context.delta * solution.progress(at: context.elapsedTime)
    }
}

extension Action {
    /// Creates an action that moves a node by a relative amount under constant acceleration.
    ///
    /// Unlike `moveBy(_:duration:)` the duration is *derived* from the distance: the node leaves at
    /// `initialSpeed`, gains `acceleration` points per second squared, and coasts once it reaches
    /// `maxSpeed`. Nodes given the same parameters therefore share a single velocity profile whatever
    /// distance each covers — the shorter move simply stops sooner — which is what makes a group of
    /// falling nodes read as being pulled by one gravity field. Applying a timing curve to
    /// `moveBy(_:duration:)` cannot do this: a curve is normalised to its action's own duration, so
    /// the acceleration it implies is `distance / duration²`, different for every distance.
    ///
    /// - Parameters:
    ///   - delta: The offset to move by. Its length sets the duration.
    ///   - acceleration: Acceleration in points per second squared. A non-finite value moves the node
    ///     instantly.
    ///   - maxSpeed: Terminal speed in points per second. `nil` leaves the node accelerating for the
    ///     whole move.
    ///   - initialSpeed: Speed in points per second at the start of the move, clamped to `maxSpeed`.
    /// - Returns: A new acceleration action.
    public static func accelerateBy(
        _ delta: Point,
        acceleration: Double,
        maxSpeed: Double? = nil,
        initialSpeed: Double = 0
    ) -> Action {
        return accelerate(
            mode: .by(delta),
            distance: Point.zero.distance(to: delta),
            acceleration: acceleration,
            maxSpeed: maxSpeed,
            initialSpeed: initialSpeed
        )
    }

    /// Creates an action that moves a node to a position under constant acceleration.
    ///
    /// See `accelerateBy(_:acceleration:maxSpeed:initialSpeed:)` for how the motion is timed.
    ///
    /// - Parameters:
    ///   - position: The position to move to. The node lands exactly here.
    ///   - origin: The position the node is expected to hold when the action starts. It only fixes the
    ///     travel distance, and so the duration, which has to be known before the action runs. The
    ///     offset actually applied is re-derived from the node's real position at that point, so a
    ///     stale `origin` skews the pacing but never the destination.
    ///   - acceleration: Acceleration in points per second squared. A non-finite value moves the node
    ///     instantly.
    ///   - maxSpeed: Terminal speed in points per second. `nil` leaves the node accelerating for the
    ///     whole move.
    ///   - initialSpeed: Speed in points per second at the start of the move, clamped to `maxSpeed`.
    /// - Returns: A new acceleration action.
    public static func accelerateTo(
        _ position: Point,
        from origin: Point,
        acceleration: Double,
        maxSpeed: Double? = nil,
        initialSpeed: Double = 0
    ) -> Action {
        return accelerate(
            mode: .to(position),
            distance: origin.distance(to: position),
            acceleration: acceleration,
            maxSpeed: maxSpeed,
            initialSpeed: initialSpeed
        )
    }

    /// The duration an acceleration action needs to cover a distance.
    ///
    /// Lets a caller line other work up with an acceleration action's pacing — the point a moving node
    /// passes part-way through its travel, for instance — without building the action to read its
    /// `duration`. The parameters match
    /// `accelerateBy(_:acceleration:maxSpeed:initialSpeed:)`.
    ///
    /// - Returns: The duration in seconds, or `0` for a move that resolves instantly.
    public static func accelerationDuration(
        distance: Double,
        acceleration: Double,
        maxSpeed: Double? = nil,
        initialSpeed: Double = 0
    ) -> TimeInterval {
        return AccelerationSolution(
            distance: distance,
            acceleration: acceleration,
            maxSpeed: maxSpeed ?? .infinity,
            initialSpeed: initialSpeed
        ).duration
    }

    /// The speed an acceleration action has built up once it has covered a distance.
    ///
    /// Lets a caller resume a move that was interrupted for reasons the motion itself knows nothing
    /// about — a node passing through a portal, say — by feeding this back in as the next action's
    /// `initialSpeed`, so the two halves read as one continuous motion instead of the node coming to a
    /// dead stop and starting over. The parameters match
    /// `accelerateBy(_:acceleration:maxSpeed:initialSpeed:)`.
    ///
    /// - Returns: The speed in points per second at the end of the move.
    public static func accelerationSpeed(
        distance: Double,
        acceleration: Double,
        maxSpeed: Double? = nil,
        initialSpeed: Double = 0
    ) -> Double {
        return AccelerationSolution(
            distance: distance,
            acceleration: acceleration,
            maxSpeed: maxSpeed ?? .infinity,
            initialSpeed: initialSpeed
        ).finalSpeed
    }

    private static func accelerate(
        mode: AccelerateAction.Mode,
        distance: Double,
        acceleration: Double,
        maxSpeed: Double?,
        initialSpeed: Double
    ) -> Action {
        let solution = AccelerationSolution(
            distance: distance,
            acceleration: acceleration,
            maxSpeed: maxSpeed ?? .infinity,
            initialSpeed: initialSpeed
        )
        return Action(
            AccelerateAction(mode: mode, solution: solution),
            duration: solution.duration
        )
    }
}
