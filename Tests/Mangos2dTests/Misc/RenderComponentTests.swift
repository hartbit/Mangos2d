import Testing
import SDL
import Mockable
@testable import Mangos2d

@Suite(.mockingSDL)
struct RenderComponentTests {

    @MainActor
    struct ContentScaleFactorTests {
        init() {
            given(mockSDL).destroySurface(.any).willReturn()
            given(mockSDL).destroyTexture(.any).willReturn()
        }

        @Test
        func textureSetterDividesSizeByContentScaleFactor() {
            let surface = createMockSurface(width: 200, height: 200)
            let texture = Texture(surface: surface, contentScaleFactor: 2)

            let component = RenderComponent(texture: texture)

            #expect(component.size.width.isApproximatelyEqual(to: 100))
            #expect(component.size.height.isApproximatelyEqual(to: 100))
        }

        @Test
        func spriteFrameWithContentScaleFactorProducesLogicalSize() {
            let surface = createMockSurface(width: 200, height: 200)
            let texture = Texture(surface: surface)
            let spriteFrame = SpriteFrame(
                texture: texture,
                frame: Rect(x: 0, y: 0, width: 200, height: 200),
                rotated: false,
                offset: .zero,
                originalSize: Size(width: 200, height: 200),
                contentScaleFactor: 2
            )

            let component = RenderComponent(spriteFrame: spriteFrame)

            // originalSize is halved by contentScaleFactor in SpriteFrame init
            #expect(component.size.width.isApproximatelyEqual(to: 100))
            #expect(component.size.height.isApproximatelyEqual(to: 100))
        }

        @Test
        func at1xTextureKeepsOriginalSize() {
            let surface = createMockSurface(width: 100, height: 100)
            let texture = Texture(surface: surface, contentScaleFactor: 1)

            let component = RenderComponent(texture: texture)

            #expect(component.size.width.isApproximatelyEqual(to: 100))
            #expect(component.size.height.isApproximatelyEqual(to: 100))
        }
    }

    @MainActor
    struct BlendModeTests {
        @Test
        func setsBlendModeAroundRenderWhenNoTexture() {
            given(mockSDL).destroyTexture(.any).willReturn()

            let renderer = MockRenderer()
            var callOrder: [String] = []

            given(renderer).setDrawBlendMode(.any)
                .willProduce { mode in
                    let name = mode == SDL_BLENDMODE_BLEND ? "blend" : "none"
                    callOrder.append("setBlendMode(\(name))")
                }
            given(renderer).renderGeometry(texture: .any, vertices: .any, indices: .any)
                .willProduce { _, _, _ in
                    callOrder.append("renderGeometry")
                }

            let component = RenderComponent(size: Size(width: 50, height: 50))
            component.render(with: renderer, worldTransform: .identity, inheritedAlpha: 1.0)

            #expect(callOrder == ["setBlendMode(blend)", "renderGeometry", "setBlendMode(none)"])
        }

        @Test
        func doesNotSetBlendModeWhenTextured() {
            given(mockSDL).destroyTexture(.any).willReturn()

            let renderer = MockRenderer()
            let mockTexture = createMockSDLTexture()
            let texture = createMockTexture()

            given(renderer).createTexture(from: .any).willReturn(mockTexture)
            given(renderer).renderGeometry(texture: .any, vertices: .any, indices: .any).willReturn()

            let component = RenderComponent(texture: texture)
            component.render(with: renderer, worldTransform: .identity, inheritedAlpha: 1.0)

            verify(renderer).setDrawBlendMode(.any).called(0)
            verify(renderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
        }
    }
}
