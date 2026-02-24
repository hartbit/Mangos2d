import Testing
import SDL
import Foundation
import Numerics
import Mockable
@testable import Mangos2d

@Suite(.mockingSDL)
struct RectNodeTests {
    @MainActor
    struct Initialization {
        init() {
            given(mockSDL).destroySurface(.any).willReturn()
        }

        @Test
        func anchorPointAndSizeInitialValues() async throws {
            let rect = RectNode(size: Size(width: 100, height: 50))

            #expect(rect.anchorPoint.x.isApproximatelyEqual(to: 0.5))
            #expect(rect.anchorPoint.y.isApproximatelyEqual(to: 0.5))
            #expect(rect.size.width.isApproximatelyEqual(to: 100))
            #expect(rect.size.height.isApproximatelyEqual(to: 50))
        }

        @Test
        func colorDefaultsToWhite() async throws {
            let rect = RectNode(size: Size(width: 100, height: 50))

            #expect(rect.color == .white)
        }
    }

    @MainActor
    class RenderTests {
        let mockRenderer: MockRenderer
        let rect: RectNode
        var capturedVertices: [SDL_Vertex]?

        init() {
            given(mockSDL).destroyTexture(.any).willReturn()

            mockRenderer = MockRenderer()
            rect = RectNode(size: Size(width: 270, height: 280))

            given(mockRenderer).setDrawBlendMode(.any).willReturn()
            given(mockRenderer)
                .renderGeometry(texture: .any, vertices: .any, indices: .any)
                .willProduce({ [weak self] texture, vertices, indices in
                    guard let self else { return }
                    self.capturedVertices = Array(vertices)
                })
        }

        @Test
        func setsVertexColorBeforeRendering() async throws {
            let customColor = Color(red: 0.8, green: 0.6, blue: 0.4, alpha: 1.0)
            rect.color = customColor
            rect.position = Point(x: 100, y: 200)

            rect.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // All vertices should have the custom color with full alpha
            let expectedColor = SDL_FColor(r: 0.8, g: 0.6, b: 0.4, a: 1.0)
            for vertex in capturedVertices ?? [] {
                #expect(vertex.color.isApproximatelyEqual(to: expectedColor))
            }
        }

        @Test
        func setsVertexColorWithDefaultWhite() async throws {
            rect.position = Point(x: 100, y: 200)

            rect.render(with: mockRenderer)

            #expect(capturedVertices?.count == 4)
            // All vertices should have white color with full alpha
            let expectedColor = SDL_FColor(r: 1.0, g: 1.0, b: 1.0, a: 1.0)
            for vertex in capturedVertices ?? [] {
                #expect(vertex.color.isApproximatelyEqual(to: expectedColor))
            }
        }

        @Test
        func setsVertexAlphaWithInheritedAlpha() async throws {
            rect.alpha = 0.8
            rect.position = Point(x: 100, y: 200)

            rect.render(with: mockRenderer)

            #expect(capturedVertices?.count == 4)
            // All vertices should have white color with inherited alpha
            let expectedColor = SDL_FColor(r: 1.0, g: 1.0, b: 1.0, a: 0.8)
            for vertex in capturedVertices ?? [] {
                #expect(vertex.color.isApproximatelyEqual(to: expectedColor))
            }
        }

        @Test
        func setsVertexAlphaWithParentInheritedAlpha() async throws {
            let parent = Node()
            parent.alpha = 0.6
            rect.alpha = 0.5
            rect.position = Point(x: 100, y: 200)

            parent.addChild(rect)
            rect.render(with: mockRenderer)

            #expect(capturedVertices?.count == 4)
            // All vertices should have white color with combined inherited alpha (0.6 * 0.5 = 0.3)
            let expectedColor = SDL_FColor(r: 1.0, g: 1.0, b: 1.0, a: 0.3)
            for vertex in capturedVertices ?? [] {
                #expect(vertex.color.isApproximatelyEqual(to: expectedColor))
            }
        }

        @Test
        func position() async throws {
            rect.position = Point(x: 603, y: 1311)

            rect.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // Verify positions
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1171)) ?? false)  // topLeft
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1171)) ?? false)  // topRight
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1451)) ?? false)  // bottomRight
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1451)) ?? false)  // bottomLeft
        }

        @Test
        func anchorPointTopRight() async throws {
            rect.position = Point(x: 603, y: 1311)
            rect.anchorPoint = Point(x: 0, y: 1)

            rect.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // Verify positions
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1031)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 873, y: 1031)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 873, y: 1311)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1311)) ?? false)
        }

        @Test
        func anchorPointBottomLeft() async throws {
            rect.position = Point(x: 603, y: 1311)
            rect.anchorPoint = Point(x: 1, y: 0)

            rect.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // Verify positions
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 333, y: 1311)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1311)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1591)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 333, y: 1591)) ?? false)
        }

        @Test
        func scale() async throws {
            rect.position = Point(x: 603, y: 1311)
            rect.scale = Scale(x: 2, y: 0.5)

            rect.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // Verify positions
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 333, y: 1241)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 873, y: 1241)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 873, y: 1381)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 333, y: 1381)) ?? false)
        }

        @Test
        func negativeXScaleFlipsHorizontally() async throws {
            rect.position = Point(x: 603, y: 1311)
            rect.scale = Scale(x: -1, y: 1)

            rect.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // Verify positions
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1171)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1171)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1451)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1451)) ?? false)
        }

        @Test
        func negativeYScaleFlipsVertically() async throws {
            rect.position = Point(x: 603, y: 1311)
            rect.scale = Scale(x: 1, y: -1)

            rect.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1451)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1451)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1171)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1171)) ?? false)
        }

        @Test
        func negativeXAndYScaleFlipsHorizontallyAndVertically() async throws {
            rect.position = Point(x: 603, y: 1311)
            rect.scale = Scale(x: -1, y: -1)

            rect.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1451)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1451)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1171)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1171)) ?? false)
        }

        @Test
        func scaleWithOffCenterAnchorPoint() async throws {
            rect.position = Point(x: 603, y: 1311)
            rect.scale = Scale(x: 2, y: 0.5)
            rect.anchorPoint = Point(x: 0, y: 0)

            rect.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1311)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 1143, y: 1311)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 1143, y: 1451)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1451)) ?? false)
        }

        @Test
        func rotation() async throws {
            rect.position = Point(x: 603, y: 1311)
            rect.zRotation = .pi / 4

            rect.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 408.545624, y: 1307.46448)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 599.464478, y: 1116.54565)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 797.454376, y: 1314.53552)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 606.535522, y: 1505.45435)) ?? false)
        }

        @Test
        func rotationWithOffcenterAnchorPoint() async throws {
            rect.position = Point(x: 603, y: 1311)
            rect.zRotation = .pi / 4
            rect.anchorPoint = Point(x: 0.2, y: 0.8)

            rect.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 406.424316, y: 1190.79187)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 597.34314, y: 999.872985)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 795.333024, y: 1197.86287)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 604.414185, y: 1388.78174)) ?? false)
        }

        @Test
        func positionScaleRotationAndAnchorPoint() async throws {
            rect.position = Point(x: 603, y: 1311)
            rect.scale = Scale(x: 2, y: 0.5)
            rect.zRotation = .pi / 3
            rect.anchorPoint = Point(x: 0.2, y: 0.8)

            rect.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 452.005157, y: 1348.53076)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 722.005126, y: 880.877014)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 843.248779, y: 950.877014)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 573.248718, y: 1418.53076)) ?? false)
        }

        @Test
        func rendersWithNoTexture() async throws {
            rect.position = Point(x: 100, y: 200)

            rect.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .value(nil), vertices: .any, indices: .any).called(1)
        }

        @Test
        func customColorWithCustomAlpha() async throws {
            let customColor = Color(red: 0.5, green: 0.3, blue: 0.7, alpha: 0.6)
            rect.color = customColor
            rect.alpha = 0.5
            rect.position = Point(x: 100, y: 200)

            rect.render(with: mockRenderer)

            #expect(capturedVertices?.count == 4)
            // All vertices should have the custom color with combined alpha (0.6 * 0.5 = 0.3)
            let expectedColor = SDL_FColor(r: 0.5, g: 0.3, b: 0.7, a: 0.3)
            for vertex in capturedVertices ?? [] {
                #expect(vertex.color.isApproximatelyEqual(to: expectedColor))
            }
        }
    }
}
