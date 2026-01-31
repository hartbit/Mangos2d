import Foundation

private struct RunOnChildActionContext: ActionContext {
    let childNode: Node?
    var childContext: (any ActionContext)?
}

private struct RunOnChildAction: TypedAction {
    typealias ContextType = RunOnChildActionContext

    let name: String
    let action: Action

    func start(with node: Node) -> RunOnChildActionContext {
        guard let childNode = node.child(withName: name) else {
            return RunOnChildActionContext(childNode: nil, childContext: nil)
        }

        return RunOnChildActionContext(
            childNode: childNode,
            childContext: action.start(with: childNode)
        )
    }

    func update(node: Node, context: inout RunOnChildActionContext, deltaTime: TimeInterval) {
        guard let childNode = context.childNode, var childContext = context.childContext else {
            return
        }

        action.update(childNode, context: &childContext, deltaTime: deltaTime)
        context.childContext = childContext
    }
}

extension Action {
    /// Creates an action that runs a child action on a node found by name.
    /// - Parameters:
    ///   - name: The name pattern to search for (supports patterns like "//name" for recursive search).
    ///   - action: The action to run on the found child node.
    /// - Returns: An action that will run the child action on the found node.
    /// - Note: If no child with the given name is found, the action does nothing.
    public static func runOnChild(withName name: String, action: Action) -> Action {
        return Action(RunOnChildAction(name: name, action: action), duration: action.duration)
    }
}
