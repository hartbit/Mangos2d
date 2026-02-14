import Foundation

private struct ScaleActionContext: ActionContext {
    let startScale: Scale
    let delta: Scale
    var elapsedTime: TimeInterval
}

private struct ScaleAction: TypedAction {
    typealias ContextType = ScaleActionContext

    enum Mode {
        case by(Scale)
        case to(Scale)
    }

    let mode: Mode
    let duration: TimeInterval

    func start(with node: Node) -> ScaleActionContext {
        let delta: Scale
        switch mode {
        case .by(let d):
            delta = d
        case .to(let target):
            delta = Scale(x: target.x - node.scale.x, y: target.y - node.scale.y)
        }
        return ScaleActionContext(startScale: node.scale, delta: delta, elapsedTime: 0)
    }

    func update(node: Node, context: inout ScaleActionContext, deltaTime: TimeInterval) {
        context.elapsedTime += deltaTime
        let t = duration > 0 ? min(context.elapsedTime / duration, 1.0) : 1.0

        node.scale = Scale(
            x: context.startScale.x + context.delta.x * t,
            y: context.startScale.y + context.delta.y * t
        )
    }
}

extension Action {
    /// Creates an action that animates a node's scale to a specific value.
    public static func scaleTo(_ scale: Scale, duration: TimeInterval) -> Action {
        return Action(ScaleAction(mode: .to(scale), duration: duration), duration: duration)
    }

    /// Creates an action that animates a node's scale uniformly to a specific value.
    public static func scaleTo(_ scale: Double, duration: TimeInterval) -> Action {
        return scaleTo(Scale(x: scale, y: scale), duration: duration)
    }

    /// Creates an action that animates a node's scale by a relative amount.
    public static func scaleBy(_ delta: Scale, duration: TimeInterval) -> Action {
        return Action(ScaleAction(mode: .by(delta), duration: duration), duration: duration)
    }

    /// Creates an action that animates a node's scale uniformly by a relative amount.
    public static func scaleBy(_ delta: Double, duration: TimeInterval) -> Action {
        return scaleBy(Scale(x: delta, y: delta), duration: duration)
    }
}
