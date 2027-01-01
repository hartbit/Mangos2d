import Testing
import SDL
import Foundation
import Numerics
import Mockable
@testable import Mangos2d

@Suite(.mockingSDL)
struct SpriteNodeTests {
    @MainActor
    struct TextureInitializer {
        init() {
            given(mockSDL).destroySurface(.any).willReturn()
        }

        @Test
        func anchorPointAndSizeInitialValues() async throws {
            let texture = createMockTexture(width: 100, height: 50)
            let sprite = SpriteNode(texture: texture)

            #expect(sprite.anchorPoint.x.isApproximatelyEqual(to: 0.5))
            #expect(sprite.anchorPoint.y.isApproximatelyEqual(to: 0.5))
            #expect(sprite.size.width.isApproximatelyEqual(to: 100))
            #expect(sprite.size.height.isApproximatelyEqual(to: 50))
        }

        @Test
        func usesTargetSizeWhenPresent() async throws {
            let baseTexture = createMockTexture(width: 100, height: 50)
            let spriteFrame = SpriteFrame(
                texture: baseTexture,
                frame: Rect(x: 0, y: 0, width: 32, height: 32),
                rotated: false,
                offset: .zero,
                originalSize: Size(width: 64, height: 48)
            )
            let sprite = SpriteNode(spriteFrame: spriteFrame)

            #expect(sprite.size.width.isApproximatelyEqual(to: 64))
            #expect(sprite.size.height.isApproximatelyEqual(to: 48))
        }
        
        @Test
        func textureAtPathInitializer() async throws {
            let mockSurface = createMockSurface(width: 120, height: 80)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)

            let sprite = try SpriteNode(textureAtPath: "test_image.png")

            #expect(sprite.size.width.isApproximatelyEqual(to: 120))
            #expect(sprite.size.height.isApproximatelyEqual(to: 80))
        }
        
        @Test
        func spriteFrameNamedInitializer() async throws {
            let baseTexture = createMockTexture(width: 200, height: 150)
            let spriteFrame = SpriteFrame(
                texture: baseTexture,
                frame: Rect(x: 10, y: 10, width: 50, height: 40),
                rotated: false,
                offset: .zero,
                originalSize: Size(width: 60, height: 50)
            )

            SpriteFrameCache.shared.addSpriteFrame(spriteFrame, withName: "test_frame")
            let sprite = SpriteNode(spriteFrameNamed: "test_frame")

            #expect(sprite.size.width.isApproximatelyEqual(to: 60))
            #expect(sprite.size.height.isApproximatelyEqual(to: 50))
        }
    }

    @MainActor
    class RenderTests {
        let mockRenderer: MockRenderer
        let mockTexture: UnsafeMutablePointer<SDL_Texture>
        let sprite: SpriteNode
        var capturedVertices: [SDL_Vertex]?

        init() {
            given(mockSDL).destroyTexture(.any).willReturn()
            given(mockSDL).destroySurface(.any).willReturn()

            mockRenderer = MockRenderer()
            mockTexture = createMockSDLTexture(width: 270, height: 280)
            sprite = SpriteNode(texture: createMockTexture(width: 270, height: 280))

            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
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
            sprite.color = customColor
            sprite.position = Point(x: 100, y: 200)

            sprite.render(with: mockRenderer)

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
            sprite.position = Point(x: 100, y: 200)

            sprite.render(with: mockRenderer)

            #expect(capturedVertices?.count == 4)
            // All vertices should have white color with full alpha
            let expectedColor = SDL_FColor(r: 1.0, g: 1.0, b: 1.0, a: 1.0)
            for vertex in capturedVertices ?? [] {
                #expect(vertex.color.isApproximatelyEqual(to: expectedColor))
            }
        }

        @Test
        func setsVertexAlphaWithInheritedAlpha() async throws {
            sprite.alpha = 0.8
            sprite.position = Point(x: 100, y: 200)

            sprite.render(with: mockRenderer)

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
            sprite.alpha = 0.5
            sprite.position = Point(x: 100, y: 200)

            parent.addChild(sprite)
            sprite.render(with: mockRenderer)

            #expect(capturedVertices?.count == 4)
            // All vertices should have white color with combined inherited alpha (0.6 * 0.5 = 0.3)
            let expectedColor = SDL_FColor(r: 1.0, g: 1.0, b: 1.0, a: 0.3)
            for vertex in capturedVertices ?? [] {
                #expect(vertex.color.isApproximatelyEqual(to: expectedColor))
            }
        }

        @Test
        func position() async throws {
            sprite.position = Point(x: 603, y: 1311)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // Verify texture coordinates (equivalent to sourceRect: x: 0, y: 0, w: 270, h: 280)
            #expect(capturedVertices?[0].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 0)) ?? false)  // topLeft
            #expect(capturedVertices?[1].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 0)) ?? false)  // topRight
            #expect(capturedVertices?[2].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 1)) ?? false)  // bottomRight
            #expect(capturedVertices?[3].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 1)) ?? false)  // bottomLeft
            // Verify positions
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1171)) ?? false)  // topLeft
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1171)) ?? false)  // topRight
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1451)) ?? false)  // bottomRight
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1451)) ?? false)  // bottomLeft
        }

        @Test
        func anchorPointTopRight() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.anchorPoint = Point(x: 0, y: 1)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // Verify texture coordinates
            #expect(capturedVertices?[0].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 0)) ?? false)
            #expect(capturedVertices?[1].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 0)) ?? false)
            #expect(capturedVertices?[2].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 1)) ?? false)
            #expect(capturedVertices?[3].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 1)) ?? false)
            // Verify positions
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1031)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 873, y: 1031)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 873, y: 1311)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1311)) ?? false)
        }

        @Test
        func anchorPointBottomLeft() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.anchorPoint = Point(x: 1, y: 0)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // Verify texture coordinates
            #expect(capturedVertices?[0].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 0)) ?? false)
            #expect(capturedVertices?[1].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 0)) ?? false)
            #expect(capturedVertices?[2].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 1)) ?? false)
            #expect(capturedVertices?[3].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 1)) ?? false)
            // Verify positions
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 333, y: 1311)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1311)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1591)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 333, y: 1591)) ?? false)
        }

        @Test
        func scale() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.scale = Scale(x: 2, y: 0.5)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // Verify texture coordinates
            #expect(capturedVertices?[0].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 0)) ?? false)
            #expect(capturedVertices?[1].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 0)) ?? false)
            #expect(capturedVertices?[2].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 1)) ?? false)
            #expect(capturedVertices?[3].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 1)) ?? false)
            // Verify positions
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 333, y: 1241)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 873, y: 1241)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 873, y: 1381)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 333, y: 1381)) ?? false)
        }

        @Test
        func negativeXScaleFlipsHorizontally() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.scale = Scale(x: -1, y: 1)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // Verify texture coordinates
            #expect(capturedVertices?[0].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 0)) ?? false)
            #expect(capturedVertices?[1].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 0)) ?? false)
            #expect(capturedVertices?[2].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 1)) ?? false)
            #expect(capturedVertices?[3].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 1)) ?? false)
            // Verify positions
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1171)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1171)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1451)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1451)) ?? false)
        }

        @Test
        func negativeYScaleFlipsVertically() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.scale = Scale(x: 1, y: -1)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            #expect(capturedVertices?[0].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 0)) ?? false)
            #expect(capturedVertices?[1].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 0)) ?? false)
            #expect(capturedVertices?[2].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 1)) ?? false)
            #expect(capturedVertices?[3].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 1)) ?? false)
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1451)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1451)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1171)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1171)) ?? false)
        }

        @Test
        func negativeXAndYScaleFlipsHorizontallyAndVertically() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.scale = Scale(x: -1, y: -1)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            #expect(capturedVertices?[0].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 0)) ?? false)
            #expect(capturedVertices?[1].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 0)) ?? false)
            #expect(capturedVertices?[2].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 1)) ?? false)
            #expect(capturedVertices?[3].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 1)) ?? false)
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1451)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1451)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1171)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1171)) ?? false)
        }

        @Test
        func scaleWithOffCenterAnchorPoint() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.scale = Scale(x: 2, y: 0.5)
            sprite.anchorPoint = Point(x: 0, y: 0)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            #expect(capturedVertices?[0].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 0)) ?? false)
            #expect(capturedVertices?[1].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 0)) ?? false)
            #expect(capturedVertices?[2].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 1)) ?? false)
            #expect(capturedVertices?[3].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 1)) ?? false)
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1311)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 1143, y: 1311)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 1143, y: 1451)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1451)) ?? false)
        }

        @Test
        func rotation() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.zRotation = .pi / 4

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            #expect(capturedVertices?[0].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 0)) ?? false)
            #expect(capturedVertices?[1].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 0)) ?? false)
            #expect(capturedVertices?[2].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 1)) ?? false)
            #expect(capturedVertices?[3].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 1)) ?? false)
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 408.545624, y: 1307.46448)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 599.464478, y: 1116.54565)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 797.454376, y: 1314.53552)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 606.535522, y: 1505.45435)) ?? false)
        }

        @Test
        func rotationWithOffcenterAnchorPoint() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.zRotation = .pi / 4
            sprite.anchorPoint = Point(x: 0.2, y: 0.8)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            #expect(capturedVertices?[0].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 0)) ?? false)
            #expect(capturedVertices?[1].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 0)) ?? false)
            #expect(capturedVertices?[2].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 1)) ?? false)
            #expect(capturedVertices?[3].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 1)) ?? false)
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 406.424316, y: 1190.79187)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 597.34314, y: 999.872985)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 795.333024, y: 1197.86287)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 604.414185, y: 1388.78174)) ?? false)
        }

        @Test
        func positionScaleRotationAndAnchorPoint() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.scale = Scale(x: 2, y: 0.5)
            sprite.zRotation = .pi / 3
            sprite.anchorPoint = Point(x: 0.2, y: 0.8)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            #expect(capturedVertices?[0].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 0)) ?? false)
            #expect(capturedVertices?[1].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 0)) ?? false)
            #expect(capturedVertices?[2].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 1, y: 1)) ?? false)
            #expect(capturedVertices?[3].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: 0, y: 1)) ?? false)
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 452.005157, y: 1348.53076)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 722.005126, y: 880.877014)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 843.248779, y: 950.877014)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 573.248718, y: 1418.53076)) ?? false)
        }
    }

    @MainActor
    final class SpriteFrameTransformationRenderTests {
        let mockRenderer: MockRenderer
        let mockTexture: UnsafeMutablePointer<SDL_Texture>
        let baseTexture: Texture
        var capturedVertices: [SDL_Vertex]?

        init() {
            given(mockSDL).destroySurface(.any).willReturn()
            given(mockSDL).destroyTexture(.any).willReturn()

            mockRenderer = MockRenderer()
            mockTexture = createMockSDLTexture(width: 512, height: 512)
            baseTexture = createMockTexture(width: 512, height: 512)

            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockRenderer)
                .renderGeometry(texture: .any, vertices: .any, indices: .any)
                .willProduce({ [weak self] texture, vertices, indices in
                    guard let self else { return }
                    self.capturedVertices = Array(vertices)
                })
        }

        @Test
        func rendersUnrotatedUntrimmedFrame() async throws {
            // Simple sprite frame extraction - no transformations
            let spriteFrame = SpriteFrame(
                texture: baseTexture,
                frame: Rect(x: 100, y: 200, width: 64, height: 48),
                rotated: false,
                offset: .zero,
                originalSize: Size(width: 64, height: 48)
            )
            let sprite = SpriteNode(spriteFrame: spriteFrame)
            sprite.position = Point(x: 300, y: 400)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // Texture coordinates should match the frame rectangle (100, 200, 64, 48) in 512x512 texture
            let left = Float(100.0 / 512.0)
            let right = Float(164.0 / 512.0)
            let top = Float(200.0 / 512.0)
            let bottom = Float(248.0 / 512.0)
            #expect(capturedVertices?[0].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: left, y: top)) ?? false)
            #expect(capturedVertices?[1].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: right, y: top)) ?? false)
            #expect(capturedVertices?[2].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: right, y: bottom)) ?? false)
            #expect(capturedVertices?[3].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: left, y: bottom)) ?? false)
            // Positions
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 268, y: 376)) ?? false)    // 300-32, 400-24
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 332, y: 376)) ?? false)   // 300+32, 400-24
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 332, y: 424)) ?? false)   // 300+32, 400+24
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 268, y: 424)) ?? false) // 300-32, 400+24
        }

        @Test
        func rendersRotatedUntrimmedFrame() async throws {
            // Sprite frame rotated 90 degrees but not trimmed
            let spriteFrame = SpriteFrame(
                texture: baseTexture,
                frame: Rect(x: 100, y: 200, width: 48, height: 64), // Frame is rotated (width/height swapped)
                rotated: true,
                offset: .zero,
                originalSize: Size(width: 64, height: 48)
            )
            let sprite = SpriteNode(spriteFrame: spriteFrame)
            sprite.position = Point(x: 300, y: 400)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // Texture coordinates should match the rotated frame rectangle (100, 200, 48, 64) in 512x512 texture
            let left = Float(100.0 / 512.0)
            let right = Float(148.0 / 512.0)
            let top = Float(200.0 / 512.0)
            let bottom = Float(264.0 / 512.0)
            #expect(capturedVertices?[0].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: left, y: top)) ?? false)
            #expect(capturedVertices?[1].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: right, y: top)) ?? false)
            #expect(capturedVertices?[2].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: right, y: bottom)) ?? false)
            #expect(capturedVertices?[3].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: left, y: bottom)) ?? false)
            // Positions - account for 90-degree rotation transformation
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 268, y: 424)) ?? false)    // 300-32, 400+24
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 268, y: 376)) ?? false)   // 300-32, 400-24
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 332, y: 376)) ?? false)   // 300+32, 400-24
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 332, y: 424)) ?? false) // 300+32, 400+24
        }

        @Test
        func rendersUnrotatedTrimmedFrame() async throws {
            // Sprite frame with trimming but no rotation
            let spriteFrame = SpriteFrame(
                texture: baseTexture,
                frame: Rect(x: 100, y: 200, width: 48, height: 32), // Trimmed size
                rotated: false,
                offset: Point(x: 2, y: 10),
                originalSize: Size(width: 64, height: 48)
            )
            let sprite = SpriteNode(spriteFrame: spriteFrame)
            sprite.position = Point(x: 300, y: 400)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // Texture coordinates should match the trimmed frame rectangle (100, 200, 48, 32) in 512x512 texture
            let left = Float(100.0 / 512.0)
            let right = Float(148.0 / 512.0)
            let top = Float(200.0 / 512.0)
            let bottom = Float(232.0 / 512.0)
            #expect(capturedVertices?[0].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: left, y: top)) ?? false)
            #expect(capturedVertices?[1].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: right, y: top)) ?? false)
            #expect(capturedVertices?[2].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: right, y: bottom)) ?? false)
            #expect(capturedVertices?[3].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: left, y: bottom)) ?? false)
            // Positions - account for trimming translation offset
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 270, y: 386)) ?? false)    // 300-32+2, 400-24+10
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 318, y: 386)) ?? false)   // 300+32-14, 400-24+10
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 318, y: 418)) ?? false)   // 300+32-14, 400+24-6
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 270, y: 418)) ?? false) // 300-32+2, 400+24-6
        }

        @Test
        func rendersRotatedAndTrimmedSpriteFrame() async throws {
            // Sprite frame with both rotation and trimming
            let spriteFrame = SpriteFrame(
                texture: baseTexture,
                frame: Rect(x: 100, y: 200, width: 32, height: 48), // Rotated and trimmed size
                rotated: true,
                offset: Point(x: 2, y: 10),
                originalSize: Size(width: 64, height: 48)
            )
            let sprite = SpriteNode(spriteFrame: spriteFrame)
            sprite.position = Point(x: 300, y: 400)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // Texture coordinates should match the rotated and trimmed frame rectangle (100, 200, 32, 48) in 512x512 texture
            let left = Float(100.0 / 512.0)
            let right = Float(132.0 / 512.0)
            let top = Float(200.0 / 512.0)
            let bottom = Float(248.0 / 512.0)
            #expect(capturedVertices?[0].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: left, y: top)) ?? false)
            #expect(capturedVertices?[1].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: right, y: top)) ?? false)
            #expect(capturedVertices?[2].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: right, y: bottom)) ?? false)
            #expect(capturedVertices?[3].tex_coord.isApproximatelyEqual(to: SDL_FPoint(x: left, y: bottom)) ?? false)
            // Positions - account for both rotation and trimming transformations combined
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 270, y: 418)) ?? false)
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 270, y: 386)) ?? false)
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 318, y: 386)) ?? false)
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 318, y: 418)) ?? false)
        }
    }

    @MainActor
    struct FrameTests {
        init() {
            given(mockSDL).destroySurface(.any).willReturn()
        }

        @Test
        func frameWithCenteredAnchorPoint() {
            let texture = createMockTexture(width: 100, height: 50)
            let sprite = SpriteNode(texture: texture)
            sprite.position = Point(x: 200, y: 100)
            sprite.anchorPoint = Point(x: 0.5, y: 0.5)

            let frame = sprite.frame

            // Centered anchor: origin = position - size/2
            #expect(frame.x.isApproximatelyEqual(to: 150))
            #expect(frame.y.isApproximatelyEqual(to: 75))
            #expect(frame.width.isApproximatelyEqual(to: 100))
            #expect(frame.height.isApproximatelyEqual(to: 50))
        }

        @Test
        func frameWithBottomLeftAnchorPoint() {
            let texture = createMockTexture(width: 100, height: 50)
            let sprite = SpriteNode(texture: texture)
            sprite.position = Point(x: 200, y: 100)
            sprite.anchorPoint = Point(x: 0, y: 0)

            let frame = sprite.frame

            // Bottom-left anchor: origin = position
            #expect(frame.x.isApproximatelyEqual(to: 200))
            #expect(frame.y.isApproximatelyEqual(to: 100))
            #expect(frame.width.isApproximatelyEqual(to: 100))
            #expect(frame.height.isApproximatelyEqual(to: 50))
        }

        @Test
        func frameWithTopRightAnchorPoint() {
            let texture = createMockTexture(width: 100, height: 50)
            let sprite = SpriteNode(texture: texture)
            sprite.position = Point(x: 200, y: 100)
            sprite.anchorPoint = Point(x: 1, y: 1)

            let frame = sprite.frame

            // Top-right anchor: origin = position - size
            #expect(frame.x.isApproximatelyEqual(to: 100))
            #expect(frame.y.isApproximatelyEqual(to: 50))
            #expect(frame.width.isApproximatelyEqual(to: 100))
            #expect(frame.height.isApproximatelyEqual(to: 50))
        }

        @Test
        func frameAtOrigin() {
            let texture = createMockTexture(width: 60, height: 40)
            let sprite = SpriteNode(texture: texture)
            sprite.position = Point(x: 0, y: 0)
            sprite.anchorPoint = Point(x: 0.5, y: 0.5)

            let frame = sprite.frame

            #expect(frame.x.isApproximatelyEqual(to: -30))
            #expect(frame.y.isApproximatelyEqual(to: -20))
            #expect(frame.width.isApproximatelyEqual(to: 60))
            #expect(frame.height.isApproximatelyEqual(to: 40))
        }

        @Test
        func frameSizeMatchesSpriteSize() {
            let texture = createMockTexture(width: 123, height: 456)
            let sprite = SpriteNode(texture: texture)

            let frame = sprite.frame

            #expect(frame.width.isApproximatelyEqual(to: 123))
            #expect(frame.height.isApproximatelyEqual(to: 456))
        }

        @Test
        func frameAccountsForScale() {
            let texture = createMockTexture(width: 100, height: 50)
            let sprite = SpriteNode(texture: texture)
            sprite.position = Point(x: 200, y: 100)
            sprite.anchorPoint = Point(x: 0.5, y: 0.5)
            sprite.setScale(2.0)

            let frame = sprite.frame

            // Scaled by 2x: size = (200, 100)
            // Centered anchor: origin = position - scaledSize/2 = (200, 100) - (100, 50) = (100, 50)
            #expect(frame.x.isApproximatelyEqual(to: 100))
            #expect(frame.y.isApproximatelyEqual(to: 50))
            #expect(frame.width.isApproximatelyEqual(to: 200))
            #expect(frame.height.isApproximatelyEqual(to: 100))
        }

        @Test
        func frameAccountsForNonUniformScale() {
            let texture = createMockTexture(width: 100, height: 100)
            let sprite = SpriteNode(texture: texture)
            sprite.position = Point(x: 0, y: 0)
            sprite.anchorPoint = Point(x: 0.5, y: 0.5)
            sprite.scale = Scale(x: 2.0, y: 0.5)

            let frame = sprite.frame

            // Scaled: size = (200, 50)
            // Centered anchor: origin = (0, 0) - (100, 25) = (-100, -25)
            #expect(frame.x.isApproximatelyEqual(to: -100))
            #expect(frame.y.isApproximatelyEqual(to: -25))
            #expect(frame.width.isApproximatelyEqual(to: 200))
            #expect(frame.height.isApproximatelyEqual(to: 50))
        }

        @Test
        func frameAccountsFor90DegreeRotation() {
            let texture = createMockTexture(width: 100, height: 50)
            let sprite = SpriteNode(texture: texture)
            sprite.position = Point(x: 0, y: 0)
            sprite.anchorPoint = Point(x: 0.5, y: 0.5)
            sprite.zRotation = .pi / 2  // 90 degrees

            let frame = sprite.frame

            // After 90° rotation, bounding box swaps width and height
            // Original size (100, 50) rotated 90° gives bounding box (50, 100)
            #expect(frame.width.isApproximatelyEqual(to: 50))
            #expect(frame.height.isApproximatelyEqual(to: 100))
            // Centered at origin
            #expect(frame.x.isApproximatelyEqual(to: -25))
            #expect(frame.y.isApproximatelyEqual(to: -50))
        }

        @Test
        func frameAccountsFor45DegreeRotation() {
            let texture = createMockTexture(width: 100, height: 100)
            let sprite = SpriteNode(texture: texture)
            sprite.position = Point(x: 0, y: 0)
            sprite.anchorPoint = Point(x: 0.5, y: 0.5)
            sprite.zRotation = .pi / 4  // 45 degrees

            let frame = sprite.frame

            // A 100x100 square rotated 45° has bounding box of ~141.4 x 141.4
            let diagonal = 100 * sqrt(2.0)
            #expect(frame.width.isApproximatelyEqual(to: diagonal, absoluteTolerance: 1e-10))
            #expect(frame.height.isApproximatelyEqual(to: diagonal, absoluteTolerance: 1e-10))
            // Centered at origin
            #expect(frame.x.isApproximatelyEqual(to: -diagonal / 2, absoluteTolerance: 1e-10))
            #expect(frame.y.isApproximatelyEqual(to: -diagonal / 2, absoluteTolerance: 1e-10))
        }

        @Test
        func frameAccountsForScaleAndRotationCombined() {
            let texture = createMockTexture(width: 100, height: 50)
            let sprite = SpriteNode(texture: texture)
            sprite.position = Point(x: 100, y: 100)
            sprite.anchorPoint = Point(x: 0.5, y: 0.5)
            sprite.setScale(2.0)
            sprite.zRotation = .pi / 2  // 90 degrees

            let frame = sprite.frame

            // Original size (100, 50), scaled 2x = (200, 100)
            // Rotated 90°: bounding box = (100, 200)
            #expect(frame.width.isApproximatelyEqual(to: 100))
            #expect(frame.height.isApproximatelyEqual(to: 200))
            // Position (100, 100) with centered anchor
            #expect(frame.x.isApproximatelyEqual(to: 50))
            #expect(frame.y.isApproximatelyEqual(to: 0))
        }
    }
}

// Exit tests aren't available on Android.
#if !os(Android)
struct SpriteFrameMisuseTests {
    @Test
    func unknownFrameNameCrashesWithTheName() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) { @MainActor in
            _ = SpriteNode(spriteFrameNamed: "Coin")
        }
        expectMessage("There is no sprite frame named 'Coin' in the cache", in: result)
    }

    @Test
    func missingImageCrashesWithThePath() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) { @MainActor in
            let frame = SpriteFrame(
                texturePath: "/missing.png",
                frame: .zero,
                rotated: false,
                offset: .zero,
                originalSize: .zero
            )
            _ = SpriteNode(spriteFrame: frame)
        }
        expectMessage("/missing.png: ", in: result)
    }
}
#endif
