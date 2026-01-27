import Foundation

private struct WaitActionContext: ActionContext {}

private struct WaitAction: TypedAction {
    typealias ContextType = WaitActionContext

    func start(with node: Node) -> WaitActionContext {
        return WaitActionContext()
    }

    func update(node: Node, context: inout WaitActionContext, deltaTime: TimeInterval) {
        // Do nothing - just wait for the duration to elapse
    }
}

extension Action {
    /// Creates an action that idles for a specified period of time.
    /// - Parameter duration: The duration of the wait, in seconds.
    /// - Returns: A new wait action.
    public static func wait(forDuration duration: TimeInterval) -> Action {
        return Action(WaitAction(), duration: duration)
    }
}
