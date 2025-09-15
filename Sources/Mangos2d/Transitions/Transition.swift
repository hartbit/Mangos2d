import Foundation
import Mockable

public final class Transition {
    /// Duration of the transition, in seconds.
    public let duration: Float

    private let typedTransition: TypedTransition

    internal init(_ typedTransition: TypedTransition, duration: Float) {
        self.duration = duration
        self.typedTransition = typedTransition
    }

    internal func start(from sourceScene: Scene, to targetScene: Scene, in transitionScene: Scene) -> Action {
        return typedTransition.start(from: sourceScene, to: targetScene, in: transitionScene)
    }
}

@Mockable
internal protocol TypedTransition {
    func start(from sourceScene: Scene, to targetScene: Scene, in transitionScene: Scene) -> Action
}
