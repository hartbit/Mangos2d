import Foundation

private struct FadeColorTransition: TypedTransition {
    let color: Color
    let duration: Double

    func start(from sourceScene: Scene, to targetScene: Scene, in transitionScene: Scene) -> Action {
        let halfDuration = TimeInterval(duration / 2)

        transitionScene.backgroundColor = color
        targetScene.alpha = 0

        return .sequence([
            .runOnChild(withName: "Source", action: .fadeOut(withDuration: halfDuration)),
            .runOnChild(withName: "Target", action: .fadeIn(withDuration: halfDuration))
        ])
    }
}

extension Transition {
    /// Creates a transition that fades the outgoing scene to a color, then fades in the incoming scene.
    /// - Parameters:
    ///   - color: The intermediate color to fade through.
    ///   - duration: The total duration of the transition in seconds.
    /// - Returns: A fade-color transition.
    public static func fade(through color: Color, duration: Double) -> Transition {
        return Transition(FadeColorTransition(color: color, duration: duration))
    }
}
