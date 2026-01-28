import Foundation

private struct MoveByActionContext: ActionContext {
    let startPosition: Point
    var elapsedTime: TimeInterval
}

private struct MoveByAction: TypedAction {
    typealias ContextType = MoveByActionContext

    let delta: Point
    let duration: TimeInterval

    func start(with node: Node) -> MoveByActionContext {
        return MoveByActionContext(
            startPosition: node.position,
            elapsedTime: 0
        )
    }

    func update(node: Node, context: inout MoveByActionContext, deltaTime: TimeInterval) {
        context.elapsedTime += deltaTime
        let t = duration > 0 ? min(context.elapsedTime / duration, 1.0) : 1.0

        node.position = Point(
            x: context.startPosition.x + delta.x * t,
            y: context.startPosition.y + delta.y * t
        )
    }
}

extension Action {
    public static func moveBy(_ delta: Point, duration: TimeInterval) -> Action {
        return Action(MoveByAction(delta: delta, duration: duration), duration: duration)
    }

    public static func moveBy(x: Double, y: Double, duration: TimeInterval) -> Action {
        return moveBy(Point(x: x, y: y), duration: duration)
    }
}
