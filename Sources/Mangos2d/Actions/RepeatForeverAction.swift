import Foundation

private struct RepeatForeverActionContext: ActionContext {
    var childContext: any ActionContext
    var childElapsedTime: TimeInterval
}

private struct RepeatForeverAction: TypedAction {
    typealias ContextType = RepeatForeverActionContext

    let action: Action

    func start(with node: Node) -> RepeatForeverActionContext {
        return RepeatForeverActionContext(
            childContext: action.start(with: node),
            childElapsedTime: 0
        )
    }

    func update(node: Node, context: inout RepeatForeverActionContext, deltaTime: TimeInterval) {
        var dt = deltaTime

        while true {
            action.update(node, context: &context.childContext, deltaTime: dt)
            context.childElapsedTime += dt

            if context.childElapsedTime < action.duration {
                break
            }

            // Restart the action
            dt = context.childElapsedTime - action.duration
            context.childContext = action.start(with: node)
            context.childElapsedTime = 0
        }
    }
}

extension Action {
    public static func repeatForever(_ action: Action) -> Action {
        guard action.duration > 0 else {
            fatalError("Can't repeat forever an action with a duration of \(action.duration)")
        }
        return Action(RepeatForeverAction(action: action), duration: .infinity)
    }
}
