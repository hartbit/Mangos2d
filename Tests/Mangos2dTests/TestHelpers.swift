import Foundation
import SDL
@testable import Mangos2d

// Shared test helpers for action testing
struct TestAction: TypedAction {
    typealias ContextType = TestActionContext
    let onStart: (() -> Void)?
    let onUpdate: ((TimeInterval) -> Void)?

    init(onStart: (() -> Void)? = nil, onUpdate: ((TimeInterval) -> Void)? = nil) {
        self.onStart = onStart
        self.onUpdate = onUpdate
    }
    
    func start(with node: Node) -> TestActionContext {
        onStart?()
        return TestActionContext()
    }
    
    func update(node: Node, context: inout TestActionContext, deltaTime: TimeInterval) {
        onUpdate?(deltaTime)
    }
}

struct TestActionContext: ActionContext {}

func createMockSurface(width: Int32, height: Int32) -> UnsafeMutablePointer<SDL_Surface> {
    let surface = UnsafeMutablePointer<SDL_Surface>.allocate(capacity: 1)
    surface.pointee = SDL_Surface(
        flags: 0,
        format: SDL_PIXELFORMAT_RGBA32,
        w: width,
        h: height,
        pitch: 0,
        pixels: nil,
        refcount: 0,
        reserved: nil
    )
    return surface
}

func createMockTexture(width: Int32, height: Int32) -> UnsafeMutablePointer<SDL_Texture> {
    let texture = UnsafeMutablePointer<SDL_Texture>.allocate(capacity: 1)
    texture.pointee = SDL_Texture(
        format: SDL_PIXELFORMAT_RGBA32,
        w: width,
        h: height,
        refcount: 0
    )
    return texture
}

extension SDL_FRect {
    func isApproximatelyEqual(to other: SDL_FRect) -> Bool {
        return x.isApproximatelyEqual(to: other.x) &&
            y.isApproximatelyEqual(to: other.y) &&
            w.isApproximatelyEqual(to: other.w) &&
            h.isApproximatelyEqual(to: other.h)
    }
}

extension SDL_FPoint {
    func isApproximatelyEqual(to other: SDL_FPoint) -> Bool {
        return x.isApproximatelyEqual(to: other.x) &&
            y.isApproximatelyEqual(to: other.y)
    }
}
