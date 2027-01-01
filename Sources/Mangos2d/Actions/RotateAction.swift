import Foundation

private struct RotateActionContext: ActionContext {
    let startRotation: Double
    let delta: Double
    var elapsedTime: TimeInterval
}

private struct RotateAction: TypedAction {
    typealias ContextType = RotateActionContext

    enum Mode {
        case by(Double)
        case to(Double)
    }

    let mode: Mode
    let duration: TimeInterval

    func start(with node: Node) -> RotateActionContext {
        let delta: Double
        switch mode {
        case .by(let d):
            delta = d
        case .to(let target):
            // Normalize to shortest path in [-pi, pi]
            delta = (target - node.zRotation).remainder(dividingBy: 2 * .pi)
        }
        return RotateActionContext(startRotation: node.zRotation, delta: delta, elapsedTime: 0)
    }

    func update(node: Node, context: inout RotateActionContext, deltaTime: TimeInterval) {
        context.elapsedTime += deltaTime
        let t = duration > 0 ? min(context.elapsedTime / duration, 1.0) : 1.0

        node.zRotation = context.startRotation + context.delta * t
    }
}

extension Action {
    public static func rotateBy(_ delta: Double, duration: TimeInterval) -> Action {
        return Action(RotateAction(mode: .by(delta), duration: duration), duration: duration)
    }

    public static func rotateTo(_ angle: Double, duration: TimeInterval) -> Action {
        guard angle.isFinite else {
            fatalError("Can't rotate to an angle of \(angle)")
        }
        return Action(RotateAction(mode: .to(angle), duration: duration), duration: duration)
    }
}
