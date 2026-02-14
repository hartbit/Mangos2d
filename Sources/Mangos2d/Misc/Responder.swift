import Foundation

/// A protocol for nodes that can respond to touch events.
@MainActor
public protocol Responder: AnyObject {
    func touchBegan(_ touch: Touch)
    func touchMoved(_ touch: Touch)
    func touchCancelled(_ touch: Touch)
    func touchEnded(_ touch: Touch)
}
