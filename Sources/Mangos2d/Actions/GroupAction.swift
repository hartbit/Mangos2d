import Foundation

private struct GroupActionContext: ActionContext {
    var childContexts: [any ActionContext]
    var childElapsedTimes: [TimeInterval]
}

private struct GroupAction: TypedAction {
    typealias ContextType = GroupActionContext

    let actions: [Action]

    func start(with node: Node) -> GroupActionContext {
        return GroupActionContext(
            childContexts: actions.map { $0.start(with: node) },
            childElapsedTimes: actions.map { _ in 0 }
        )
    }

    func update(node: Node, context: inout GroupActionContext, deltaTime: TimeInterval) {
        for (i, action) in actions.enumerated() {
            if context.childElapsedTimes[i] < action.duration || (action.duration == 0 && context.childElapsedTimes[i] == 0) {
                action.update(node, context: &context.childContexts[i], deltaTime: deltaTime)
                context.childElapsedTimes[i] += deltaTime
            }
        }
    }
}

extension Action {
    public static func group(_ actions: [Action]) -> Action {
        guard !actions.isEmpty else { return .wait(forDuration: 0) }
        let duration = actions.map(\.duration).max()!
        return Action(GroupAction(actions: actions), duration: duration)
    }
}
