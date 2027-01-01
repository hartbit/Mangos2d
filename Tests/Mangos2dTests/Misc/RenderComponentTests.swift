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
    struct FailedTextureTests {
        @Test
        func drawsNothing() {
            given(mockSDL).destroySurface(.any).willReturn()
            let renderer = MockRenderer()
            given(renderer).createTexture(from: .any).willReturn(nil)

            RenderComponent(texture: createMockTexture())
                .render(with: renderer, worldTransform: .identity, inheritedAlpha: 1)

            verify(renderer).setDrawBlendMode(.any).called(0)
            verify(renderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(0)
        }
    }

    @MainActor
    struct GeometryTests {
        @Test
        func passesQuadVerticesAndIndicesToRenderer() {
            let renderer = MockRenderer()
            var renderedVertices: [SDL_Vertex] = []
            var renderedIndices: [Int32] = []

            given(renderer).setDrawBlendMode(.any).willReturn()
            given(renderer).renderGeometry(texture: .any, vertices: .any, indices: .any)
                .willProduce { _, vertices, indices in
                    renderedVertices = Array(vertices)
                    renderedIndices = Array(indices)
                }

            let component = RenderComponent(size: Size(width: 50, height: 20))
            component.color = Color(red: 1, green: 0.5, blue: 0.25, alpha: 1)
            component.render(with: renderer, worldTransform: .identity, inheritedAlpha: 0.5)

            let scale = Float(Director.shared.displayScale)
            let expectedPositions = [(0, 0), (50, 0), (50, 20), (0, 20)].map { x, y in
                SDL_FPoint(x: x * scale, y: y * scale)
            }
            #expect(renderedVertices.count == 4)
            for (vertex, expectedPosition) in zip(renderedVertices, expectedPositions) {
                #expect(vertex.position.isApproximatelyEqual(to: expectedPosition))
                #expect(vertex.color.r.isApproximatelyEqual(to: 1))
                #expect(vertex.color.g.isApproximatelyEqual(to: 0.5))
                #expect(vertex.color.b.isApproximatelyEqual(to: 0.25))
                #expect(vertex.color.a.isApproximatelyEqual(to: 0.5))
            }
            #expect(renderedIndices == [0, 1, 2, 0, 2, 3])
        }
    }

    @MainActor
    struct BlendModeTests {
        @Test
        func setsBlendModeAroundRenderWhenNoTexture() {
            given(mockSDL).destroyTexture(.any).willReturn()
            given(mockSDL).destroySurface(.any).willReturn()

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
            given(mockSDL).destroySurface(.any).willReturn()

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
