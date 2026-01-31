import Foundation

private struct FadeActionContext: ActionContext {
    let startAlpha: Double
    var elapsedTime: TimeInterval
}

private struct FadeAction: TypedAction {
    typealias ContextType = FadeActionContext

    let targetAlpha: Double
    let duration: TimeInterval

    func start(with node: Node) -> FadeActionContext {
        return FadeActionContext(
            startAlpha: node.alpha,
            elapsedTime: 0
        )
    }

    func update(node: Node, context: inout FadeActionContext, deltaTime: TimeInterval) {
        context.elapsedTime += deltaTime
        let t = duration > 0 ? min(context.elapsedTime / duration, 1.0) : 1.0

        node.alpha = context.startAlpha + (targetAlpha - context.startAlpha) * t
    }
}

extension Action {
    /// Creates an action that animates a node's alpha to 1.0.
    /// - Parameter duration: The duration of the animation in seconds.
    /// - Returns: An action that fades the node in.
    public static func fadeIn(withDuration duration: TimeInterval) -> Action {
        return Action(FadeAction(targetAlpha: 1.0, duration: duration), duration: duration)
    }

    /// Creates an action that animates a node's alpha to 0.0.
    /// - Parameter duration: The duration of the animation in seconds.
    /// - Returns: An action that fades the node out.
    public static func fadeOut(withDuration duration: TimeInterval) -> Action {
        return Action(FadeAction(targetAlpha: 0.0, duration: duration), duration: duration)
    }

    /// Creates an action that animates a node's alpha to a specific value.
    /// - Parameters:
    ///   - alpha: The target alpha value (0.0 to 1.0).
    ///   - duration: The duration of the animation in seconds.
    /// - Returns: An action that fades the node to the target alpha.
    public static func fadeTo(_ alpha: Double, duration: TimeInterval) -> Action {
        return Action(FadeAction(targetAlpha: alpha, duration: duration), duration: duration)
    }
}
