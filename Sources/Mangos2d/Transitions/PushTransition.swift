import Foundation

private struct PushTransition: TypedTransition {
    let direction: TransitionDirection
    let duration: Double

    func start(from sourceScene: Scene, to targetScene: Scene, in transitionScene: Scene) -> Action {
        let windowSize = Director.shared.windowSize

        let sourceTarget: Point
        let targetStart: Point

        switch direction {
        case .up:
            sourceTarget = Point(x: 0, y: -windowSize.height)
            targetStart = Point(x: 0, y: windowSize.height)
        case .down:
            sourceTarget = Point(x: 0, y: windowSize.height)
            targetStart = Point(x: 0, y: -windowSize.height)
        case .left:
            sourceTarget = Point(x: -windowSize.width, y: 0)
            targetStart = Point(x: windowSize.width, y: 0)
        case .right:
            sourceTarget = Point(x: windowSize.width, y: 0)
            targetStart = Point(x: -windowSize.width, y: 0)
        }

        let timeInterval = TimeInterval(duration)

        return .easeInOut(.group([
            .runOnChild(withName: "Source", action: .moveTo(sourceTarget, duration: timeInterval)),
            .runOnChild(withName: "Target", action: .sequence([
                .moveTo(targetStart, duration: 0),
                .moveTo(.zero, duration: timeInterval)
            ]))
        ]))
    }
}

extension Transition {
    /// Creates a transition where the new scene pushes the old scene out in the specified direction.
    /// - Parameters:
    ///   - direction: The direction the scenes move.
    ///   - duration: The duration of the transition in seconds.
    /// - Returns: A push transition.
    public static func push(_ direction: TransitionDirection, duration: Double) -> Transition {
        return Transition(PushTransition(direction: direction, duration: duration))
    }
}
