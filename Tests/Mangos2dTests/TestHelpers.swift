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

func createTestTexture(width: Int32 = 32, height: Int32 = 32) -> Texture {
    let surface = createMockSurface(width: width, height: height)
    return Texture(surface: surface)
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

// MARK: - Sprite Sheet Test Helpers

func createMockSpriteSheetData(
    frameNames: [String],
    imageName: String = "test-atlas.png",
    frameSize: (width: Int, height: Int) = (32, 32),
    originalSize: (width: Int, height: Int)? = nil,
    rotated: Bool = false,
    trimOffset: (x: Int, y: Int) = (0, 0)
) -> Data {
    var sprites: [String: Any] = [:]
    let actualOriginalSize = originalSize ?? frameSize
    
    for frameName in frameNames {
        sprites[frameName] = [
            "frame": ["x": 0, "y": 0, "width": frameSize.width, "height": frameSize.height],
            "rotated": rotated,
            "offset": ["x": trimOffset.x, "y": trimOffset.y],
            "originalSize": ["width": actualOriginalSize.width, "height": actualOriginalSize.height]
        ]
    }
    
    let spriteSheetDefinition: [String: Any] = [
        "version": 1,
        "metadata": [
            "image": imageName,
            "scale": "1",
            "hash": "test"
        ],
        "sprites": sprites
    ]
    
    return try! JSONSerialization.data(withJSONObject: spriteSheetDefinition, options: [])
}
