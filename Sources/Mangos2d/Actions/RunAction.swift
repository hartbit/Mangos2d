import Foundation

private struct RunActionContext: ActionContext {
    var hasRun: Bool
}

private struct RunAction: TypedAction {
    typealias ContextType = RunActionContext

    let callback: () -> Void

    func start(with node: Node) -> RunActionContext {
        return RunActionContext(hasRun: false)
    }

    func update(node: Node, context: inout RunActionContext, deltaTime: TimeInterval) {
        guard !context.hasRun else { return }
        callback()
        context.hasRun = true
    }
}

extension Action {
    public static func run(_ callback: @escaping () -> Void) -> Action {
        return Action(RunAction(callback: callback), duration: 0)
    }
}
