import Foundation

private struct MoveToActionContext: ActionContext {
    let startPosition: Point
    var elapsedTime: TimeInterval
}

private struct MoveToAction: TypedAction {
    typealias ContextType = MoveToActionContext

    let targetPosition: Point
    let duration: TimeInterval

    func start(with node: Node) -> MoveToActionContext {
        return MoveToActionContext(
            startPosition: node.position,
            elapsedTime: 0
        )
    }

    func update(node: Node, context: inout MoveToActionContext, deltaTime: TimeInterval) {
        context.elapsedTime += deltaTime
        let t = duration > 0 ? min(context.elapsedTime / duration, 1.0) : 1.0

        node.position = Point(
            x: context.startPosition.x + (targetPosition.x - context.startPosition.x) * t,
            y: context.startPosition.y + (targetPosition.y - context.startPosition.y) * t
        )
    }
}

extension Action {
    public static func moveTo(_ position: Point, duration: TimeInterval) -> Action {
        return Action(MoveToAction(targetPosition: position, duration: duration), duration: duration)
    }

    public static func moveTo(x: Double, y: Double, duration: TimeInterval) -> Action {
        return Action(MoveToAction(targetPosition: Point(x: x, y: y), duration: duration), duration: duration)
    }
}
