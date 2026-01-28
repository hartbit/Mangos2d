import Foundation

/// An object that is run by a node to change its structure or content.
@MainActor
public final class Action {
    /// The duration required to complete an action, in seconds.
    public let duration: TimeInterval

    private let starter: (Node) -> ActionContext
    private let updater: (Node, inout ActionContext, TimeInterval) -> Void

    internal init<T: TypedAction>(_ typedAction: T, duration: TimeInterval) {
        self.duration = duration
        self.starter = { node in
            return typedAction.start(with: node)
        }
        self.updater = { node, context, deltaTime in
            var typedContext = context as! T.ContextType
            typedAction.update(node: node, context: &typedContext, deltaTime: deltaTime)
            context = typedContext
        }
    }

    internal func start(with node: Node) -> ActionContext {
        return starter(node)
    }

    internal func update(_ node: Node, context: inout ActionContext, deltaTime: TimeInterval) {
        return updater(node, &context, deltaTime)
    }
}

internal protocol ActionContext {}

@MainActor
internal protocol TypedAction {
    associatedtype ContextType: ActionContext

    func start(with node: Node) -> ContextType
    func update(node: Node, context: inout ContextType, deltaTime: TimeInterval)
}
