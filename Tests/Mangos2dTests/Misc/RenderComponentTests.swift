import Testing
import SDL
import Mockable
@testable import Mangos2d

@Suite(.mockingSDL)
struct RenderComponentTests {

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
