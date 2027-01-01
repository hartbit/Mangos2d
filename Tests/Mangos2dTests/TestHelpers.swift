import Foundation
import SDL
import Testing
import Mockable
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

// Exit tests aren't available on Android.
#if !os(Android)
/// Checks what a process that was expected to crash printed. The exit test must observe `\.standardErrorContent`.
func expectMessage(_ message: String, in result: ExitTest.Result?, sourceLocation: SourceLocation = #_sourceLocation) {
    let output = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
    #expect(output.contains(message), sourceLocation: sourceLocation)
}
#endif

/// Makes the images that sprite sheets and bitmap fonts refer to exist.
func stubExistingImages() {
    given(mockSDL).getPathInfo(at: .matching { $0.hasSuffix(".png") }).willReturn(SDL_PathInfo())
}

func createMockSurface(width: Int32 = 32, height: Int32 = 32) -> UnsafeMutablePointer<SDL_Surface> {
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

func createMockSDLTexture(width: Int32 = 32, height: Int32 = 32) -> UnsafeMutablePointer<SDL_Texture> {
    let texture = UnsafeMutablePointer<SDL_Texture>.allocate(capacity: 1)
    texture.pointee = SDL_Texture(
        format: SDL_PIXELFORMAT_RGBA32,
        w: width,
        h: height,
        refcount: 0
    )
    return texture
}

func createMockTexture(width: Int32 = 32, height: Int32 = 32) -> Texture {
    let surface = createMockSurface(width: width, height: height)
    return Texture(surface: surface)
}

func createMockFont() -> TTFFont {
    let fontPointer = OpaquePointer(bitPattern: 0x1000)!
    return TTFFont(sdlFont: fontPointer, originalFont: nil)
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

extension SDL_FColor {
    func isApproximatelyEqual(to other: SDL_FColor) -> Bool {
        return r.isApproximatelyEqual(to: other.r) &&
            g.isApproximatelyEqual(to: other.g) &&
            b.isApproximatelyEqual(to: other.b) &&
            a.isApproximatelyEqual(to: other.a)
    }
}

func createMockSpriteSheetData(
    frameNames: [String],
    imageName: String = "test-atlas.png",
    frameSize: (width: Int, height: Int) = (32, 32),
    originalSize: (width: Int, height: Int)? = nil,
    rotated: Bool = false,
    trimOffset: (x: Int, y: Int) = (0, 0),
    relatedMultiPacks: [String]? = nil
) -> Data {
    var frames: [String: Any] = [:]
    let actualOriginalSize = originalSize ?? frameSize

    for frameName in frameNames {
        frames[frameName] = [
            "frame": ["x": 0, "y": 0, "w": frameSize.width, "h": frameSize.height],
            "rotated": rotated,
            "trimmed": trimOffset.x != 0 || trimOffset.y != 0,
            "spriteSourceSize": ["x": trimOffset.x, "y": trimOffset.y, "w": frameSize.width, "h": frameSize.height],
            "sourceSize": ["w": actualOriginalSize.width, "h": actualOriginalSize.height]
        ]
    }

    var meta: [String: Any] = [
        "image": imageName,
        "scale": "1"
    ]
    if let relatedMultiPacks {
        meta["related_multi_packs"] = relatedMultiPacks
    }

    let spriteSheetDefinition: [String: Any] = [
        "frames": frames,
        "meta": meta
    ]

    return try! JSONSerialization.data(withJSONObject: spriteSheetDefinition, options: [])
}

private let sdlLock = AsyncLock()

struct MockSDLTrait: TestTrait, SuiteTrait, TestScoping {
    let isRecursive = true

    func provideScope(
        for test: Test,
        testCase: Test.Case?,
        performing function: @Sendable () async throws -> Void
    ) async throws {
        try await sdlLock.withLock {
            sdl = mockSDL
            
            defer {
                mockSDL.reset()
                sdl = realSDL
                
                // TODO: Get rid of the Task.detached once we move to Swift 6.4
                Task.detached {
                    await MainActor.run {
                        // Reset state so the shared singleton doesn't leak across tests.
                        Director.shared.displayScale = 1
                        Director.shared.minAspectRatio = nil
                        Director.shared.maxAspectRatio = nil
                        Director.shared.aspectRatioMode = .window
                        Director.shared.isBoxed = false
                        Director.shared.fullWindowSize = .zero
                        Director.shared.viewport = .zero
                        Director.shared.safeArea = .zero
                    }
                }
            }
            
            try await function()
        }
    }
}

extension Trait where Self == MockSDLTrait {
    static var mockingSDL: Self { Self() }
}

/// Runs a test against the real `SDL` implementation, taking the same lock as `MockSDLTrait`
/// so it never races with mock-based suites mutating the global `sdl`.
struct RealSDLTrait: TestTrait, SuiteTrait, TestScoping {
    let isRecursive = true

    func provideScope(
        for test: Test,
        testCase: Test.Case?,
        performing function: @Sendable () async throws -> Void
    ) async throws {
        try await sdlLock.withLock {
            sdl = realSDL
            try await function()
        }
    }
}

extension Trait where Self == RealSDLTrait {
    static var usingRealSDL: Self { Self() }
}

extension RenderableNode {
    /// Helper function to render a renderable node using its render components.
    @MainActor func render(with renderer: MockRenderer) {
        for component in renderComponents {
            component.render(
                with: renderer,
                worldTransform: worldTransform,
                inheritedAlpha: inheritedAlpha
            )
        }
    }
}
