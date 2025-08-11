import Testing
import SDL
import Foundation
import Numerics
import Mockable
@testable import Mangos2d

struct SpriteNodeTests {
    @MainActor
    struct TextureInitializer {
        @Test
        func anchorPointAndSizeInitialValues() async throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 100, height: 50)

            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            sdl = mockSDL

            let texture = Texture(path: "test_sprite.png")
            let sprite = SpriteNode(texture: texture)

            #expect(sprite.anchorPoint.x.isApproximatelyEqual(to: 0.5))
            #expect(sprite.anchorPoint.y.isApproximatelyEqual(to: 0.5))
            #expect(sprite.size.width.isApproximatelyEqual(to: 100))
            #expect(sprite.size.height.isApproximatelyEqual(to: 50))
        }
    }

    @MainActor
    class RenderTests {
        let mockRenderer: MockRenderer
        let mockTexture: UnsafeMutablePointer<SDL_Texture>
        let sprite: SpriteNode
        var sourceRect: SDL_FRect?
        var targetTopLeft: SDL_FPoint?
        var targetTopRight: SDL_FPoint?
        var targetBottomLeft: SDL_FPoint?

        init() {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 270, height: 280)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            sdl = mockSDL

            mockRenderer = MockRenderer()
            mockTexture = createMockTexture(width: 270, height: 280)
            sprite = SpriteNode(texture: Texture(path: "test_sprite.png"))

            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockRenderer).setTextureColor(.any, color: .any).willReturn()
            given(mockRenderer).setTextureAlpha(.any, alpha: .any).willReturn()
            given(mockRenderer)
                .renderTexture(.any, sourceRect: .any, targetTopLeft: .any, targetTopRight: .any, targetBottomLeft: .any)
                .willProduce({ [weak self] texture, sourceRect, targetTopLeft, targetTopRight, targetBottomLeft in
                    guard let self else { return }
                    self.sourceRect = sourceRect?.pointee
                    self.targetTopLeft = targetTopLeft?.pointee
                    self.targetTopRight = targetTopRight?.pointee
                    self.targetBottomLeft = targetBottomLeft?.pointee
                })
        }

        @Test
        func position() async throws {
            sprite.position = Point(x: 603, y: 1311)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 0, y: 0, w: 270, h: 280)) ?? true)
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1171)) ?? false)
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1171)) ?? false)
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1451)) ?? false)
        }

        @Test
        func anchorPointTopRight() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.anchorPoint = Point(x: 0, y: 1)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 0, y: 0, w: 270, h: 280)) ?? true)
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1031)) ?? false)
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 873, y: 1031)) ?? false)
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1311)) ?? false)
        }

        @Test
        func anchorPointBottomLeft() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.anchorPoint = Point(x: 1, y: 0)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 0, y: 0, w: 270, h: 280)) ?? true)
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 333, y: 1311)) ?? false)
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1311)) ?? false)
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 333, y: 1591)) ?? false)
        }

        @Test
        func scale() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.scale = Scale(x: 2, y: 0.5)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 0, y: 0, w: 270, h: 280)) ?? true)
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 333, y: 1241)) ?? false)
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 873, y: 1241)) ?? false)
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 333, y: 1381)) ?? false)
        }

        @Test
        func negativeXScaleFlipsHorizontally() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.scale = Scale(x: -1, y: 1)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 0, y: 0, w: 270, h: 280)) ?? true)
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1171)) ?? false)
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1171)) ?? false)
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1451)) ?? false)
        }

        @Test
        func negativeYScaleFlipsVertically() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.scale = Scale(x: 1, y: -1)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 0, y: 0, w: 270, h: 280)) ?? true)
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1451)) ?? false)
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1451)) ?? false)
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1171)) ?? false)
        }

        @Test
        func negativeXAndYScaleFlipsHorizontallyAndVertically() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.scale = Scale(x: -1, y: -1)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 0, y: 0, w: 270, h: 280)) ?? true)
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1451)) ?? false)
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 468, y: 1451)) ?? false)
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 738, y: 1171)) ?? false)
        }

        @Test
        func scaleWithOffCenterAnchorPoint() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.scale = Scale(x: 2, y: 0.5)
            sprite.anchorPoint = Point(x: 0, y: 0)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 0, y: 0, w: 270, h: 280)) ?? true)
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1311)) ?? false)
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 1143, y: 1311)) ?? false)
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 603, y: 1451)) ?? false)
        }

        @Test
        func rotation() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.zRotation = .pi / 4

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 0, y: 0, w: 270, h: 280)) ?? true)
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 408.545624, y: 1307.46448)) ?? false)
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 599.464478, y: 1116.54565)) ?? false)
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 606.535522, y: 1505.45435)) ?? false)
        }

        @Test
        func rotationWithOffcenterAnchorPoint() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.zRotation = .pi / 4
            sprite.anchorPoint = Point(x: 0.2, y: 0.8)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 0, y: 0, w: 270, h: 280)) ?? true)
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 406.424316, y: 1190.79187)) ?? false)
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 597.34314, y: 999.872985)) ?? false)
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 604.414185, y: 1388.78174)) ?? false)
        }

        @Test
        func positionScaleRotationAndAnchorPoint() async throws {
            sprite.position = Point(x: 603, y: 1311)
            sprite.scale = Scale(x: 2, y: 0.5)
            sprite.zRotation = .pi / 3
            sprite.anchorPoint = Point(x: 0.2, y: 0.8)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 0, y: 0, w: 270, h: 280)) ?? true)
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 452.005157, y: 1348.53076)) ?? false)
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 722.005126, y: 880.877014)) ?? false)
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 573.248718, y: 1418.53076)) ?? false)
        }

        @Test
        func setsTextureColorBeforeRendering() async throws {
            let customColor = Color(red: 0.8, green: 0.6, blue: 0.4, alpha: 1.0)
            sprite.color = customColor
            sprite.position = Point(x: 100, y: 200)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).setTextureColor(.value(mockTexture), color: .value(customColor)).called(1)
            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
        }

        @Test
        func setsTextureColorWithDefaultWhite() async throws {
            sprite.position = Point(x: 100, y: 200)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).setTextureColor(.value(mockTexture), color: .value(Color.white)).called(1)
        }

        @Test
        func setsTextureAlphaWithInheritedAlpha() async throws {
            sprite.alpha = 0.8
            sprite.position = Point(x: 100, y: 200)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).setTextureAlpha(.value(mockTexture), alpha: .value(0.8)).called(1)
        }

        @Test
        func setsTextureAlphaWithParentInheritedAlpha() async throws {
            let parent = Node()
            parent.alpha = 0.6
            sprite.alpha = 0.5
            sprite.position = Point(x: 100, y: 200)

            parent.addChild(sprite)
            sprite.render(with: mockRenderer)

            verify(mockRenderer).setTextureAlpha(.value(mockTexture), alpha: .value(0.3)).called(1) // 0.6 * 0.5
        }
    }
}
