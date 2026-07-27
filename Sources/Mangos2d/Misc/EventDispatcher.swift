import Foundation
import SDL

@MainActor
final class EventDispatcher {
    private var touchCapturingResponders: [UInt64: Responder] = [:]

    func dispatchEvent(_ event: UnsafeMutablePointer<SDL_Event>) {
        switch SDL_EventType(rawValue: event.pointee.type) {
        case SDL_EVENT_FINGER_DOWN:
            // Suppress new touches while a scene transition is animating so users can't trigger
            // overlapping transitions by tapping during the animation. Touches already in flight
            // (motion/up/cancel) still reach their captured responder.
            guard !Director.shared.isTransitioning, let scene = Director.shared.scene else { return }
            let touch = Touch(event: event.pointee.tfinger)
            let touchLocation = touch.location(in: nil)
            
            // Suppress touches that start in the letterboxes/pillarboxes.
            let windowBounds = Rect(origin: .zero, size: Director.shared.windowSize)
            guard windowBounds.contains(touchLocation) else { return }

            // Hit-test to find a responder for this touch
            if let responder = scene.hitTest(at: touchLocation) {
                touchCapturingResponders[event.pointee.tfinger.fingerID] = responder
                responder.touchBegan(touch)
            }

        case SDL_EVENT_FINGER_MOTION:
            guard let responder = touchCapturingResponders[event.pointee.tfinger.fingerID] else { return }
            let touch = Touch(event: event.pointee.tfinger)
            responder.touchMoved(touch)

        case SDL_EVENT_FINGER_UP:
            guard let responder = touchCapturingResponders.removeValue(forKey: event.pointee.tfinger.fingerID) else { return }
            let touch = Touch(event: event.pointee.tfinger)
            responder.touchEnded(touch)

        case SDL_EVENT_FINGER_CANCELED:
            guard let responder = touchCapturingResponders.removeValue(forKey: event.pointee.tfinger.fingerID) else { return }
            let touch = Touch(event: event.pointee.tfinger)
            responder.touchCancelled(touch)

        default:
            break
        }
    }
}
