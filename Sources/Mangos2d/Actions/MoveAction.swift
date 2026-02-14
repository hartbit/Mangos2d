import Foundation

private struct MoveActionContext: ActionContext {
    let startPosition: Point
    let delta: Point
    var elapsedTime: TimeInterval
}

private struct MoveAction: TypedAction {
    typealias ContextType = MoveActionContext

    enum Mode {
        case by(Point)
        case to(Point)
    }

    let mode: Mode
    let duration: TimeInterval

    func start(with node: Node) -> MoveActionContext {
        let delta: Point
        switch mode {
        case .by(let d):
            delta = d
        case .to(let target):
            delta = Point(x: target.x - node.position.x, y: target.y - node.position.y)
        }
        return MoveActionContext(startPosition: node.position, delta: delta, elapsedTime: 0)
    }

    func update(node: Node, context: inout MoveActionContext, deltaTime: TimeInterval) {
        context.elapsedTime += deltaTime
        let t = duration > 0 ? min(context.elapsedTime / duration, 1.0) : 1.0

        node.position = Point(
            x: context.startPosition.x + context.delta.x * t,
            y: context.startPosition.y + context.delta.y * t
        )
    }
}

extension Action {
    public static func moveBy(_ delta: Point, duration: TimeInterval) -> Action {
        return Action(MoveAction(mode: .by(delta), duration: duration), duration: duration)
    }

    public static func moveBy(x: Double, y: Double, duration: TimeInterval) -> Action {
        return moveBy(Point(x: x, y: y), duration: duration)
    }

    public static func moveTo(_ position: Point, duration: TimeInterval) -> Action {
        return Action(MoveAction(mode: .to(position), duration: duration), duration: duration)
    }

    public static func moveTo(x: Double, y: Double, duration: TimeInterval) -> Action {
        return moveTo(Point(x: x, y: y), duration: duration)
    }
}
