import Foundation

private struct FadeColorTransition: TypedTransition {
    let color: Color
    let duration: Double

    func start(from sourceScene: Scene, to targetScene: Scene, in transitionScene: Scene) -> Action {
        let halfDuration = TimeInterval(duration / 2)
        let overlay = RectNode(size: Director.shared.windowSize)
        overlay.name = "Overlay"
        overlay.color = color
        overlay.anchorPoint = .zero
        overlay.alpha = 0
        overlay.zPosition = 1000
        transitionScene.addChild(overlay)
        targetScene.isHidden = true

        return .sequence([
            .runOnChild(withName: "Overlay", action: .fadeIn(withDuration: halfDuration)),
            .run {
                sourceScene.isHidden = true
                targetScene.isHidden = false
            },
            .runOnChild(withName: "Overlay", action: .fadeOut(withDuration: halfDuration))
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
