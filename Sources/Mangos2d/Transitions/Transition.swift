import Foundation
import Mockable

@MainActor
public final class Transition {
    private let typedTransition: TypedTransition

    internal init(_ typedTransition: TypedTransition) {
        self.typedTransition = typedTransition
    }

    internal func start(from sourceScene: Scene, to targetScene: Scene, in transitionScene: Scene) -> Action {
        return typedTransition.start(from: sourceScene, to: targetScene, in: transitionScene)
    }
}

@MainActor
@Mockable
internal protocol TypedTransition {
    func start(from sourceScene: Scene, to targetScene: Scene, in transitionScene: Scene) -> Action
}
