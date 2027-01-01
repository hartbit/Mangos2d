import Foundation

private struct SequenceActionContext: ActionContext {
    var currentActionIndex: Int
    var currentActionContext: any ActionContext
    var currentActionElapsedTime: TimeInterval
}

private struct SequenceAction: TypedAction {
    typealias ContextType = SequenceActionContext

    let actions: [Action]

    func start(with node: Node) -> SequenceActionContext {
        // Start the first action.
        return SequenceActionContext(
            currentActionIndex: 0,
            currentActionContext: actions[0].start(with: node),
            currentActionElapsedTime: 0
        )
    }

    func update(node: Node, context: inout SequenceActionContext, deltaTime: TimeInterval) {
        var currentAction = actions[context.currentActionIndex]

        var dt = deltaTime

        while true {
            currentAction.update(node, context: &context.currentActionContext, deltaTime: dt)
            context.currentActionElapsedTime += dt

            if context.currentActionElapsedTime < currentAction.duration || context.currentActionIndex == actions.count - 1 {
                break
            }

            dt = context.currentActionElapsedTime - currentAction.duration
            context.currentActionElapsedTime = 0
            context.currentActionIndex += 1
            currentAction = actions[context.currentActionIndex]
            context.currentActionContext = currentAction.start(with: node)
        }
    }
}

extension Action {
    public static func sequence(_ actions: [Action]) -> Action {
        guard !actions.isEmpty else { return .wait(forDuration: 0) }
        let duration = actions.reduce(0) { $0 + $1.duration }
        return Action(SequenceAction(actions: actions), duration: duration)
    }
}
