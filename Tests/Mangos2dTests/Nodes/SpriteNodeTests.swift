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

        @Test
        func usesTargetSizeWhenPresent() async throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 100, height: 50)

            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            sdl = mockSDL

            let baseTexture = Texture(path: "test_sprite.png")
            let textureWithTargetSize = Texture(
                texture: baseTexture,
                frame: Rect(x: 0, y: 0, width: 32, height: 32),
                targetSize: Size(width: 64, height: 48),
                rotated: false,
                trimOffset: .zero
            )
            let sprite = SpriteNode(texture: textureWithTargetSize)

            #expect(sprite.size.width.isApproximatelyEqual(to: 64))
            #expect(sprite.size.height.isApproximatelyEqual(to: 48))
        }
    }

    @MainActor
    struct ImagePathInitializerTests {
        @Test
        func findsCachedTexture() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 100, height: 50)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            sdl = mockSDL

            let texture = Texture(path: "test_sprite.png")
            TextureCache.shared.addTexture(texture, forKey: "mykey")

            let sprite = SpriteNode(imagePath: "mykey")

            #expect(sprite.texture === texture)
        }

        @Test
        func findsAtlasFrame() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()

            sdl = mockSDL
            let cache = TextureCache.shared
            let atlas = createMockAtlasForSpriteTests(frameNames: ["player_idle"])

            cache.addTexturesFromAtlas(atlas)

            let sprite = SpriteNode(imagePath: "player_idle")

            #expect(sprite.texture != nil)
            #expect(sprite.texture === cache.texture(forKey: "player_idle"))
        }

        @Test
        func findsPrefixedAtlasFrame() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()

            sdl = mockSDL
            let cache = TextureCache.shared
            let atlas = createMockAtlasForSpriteTests(frameNames: ["walk_01", "walk_02"])

            cache.addTexturesFromAtlas(atlas, withKeyPrefix: "character")

            let sprite = SpriteNode(imagePath: "character.walk_01")

            #expect(sprite.texture != nil)
            #expect(sprite.texture === cache.texture(forKey: "character.walk_01"))
        }

        @Test
        func fallsBackToFileWhenNotInCache() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 64, height: 64)
            given(mockSDL).loadImage(at: .value("fallback_texture.png")).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()

            sdl = mockSDL

            // Don't add anything to cache, force fallback to file loading
            let sprite = SpriteNode(imagePath: "fallback_texture.png")

            #expect(sprite.texture != nil)
            #expect(sprite.size.width.isApproximatelyEqual(to: 64))
            #expect(sprite.size.height.isApproximatelyEqual(to: 64))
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
        func sizeDiffersFromTextureSize() async throws {
            sprite.position = Point(x: 600, y: 1300)
            sprite.size = Size(width: 100, height: 50) // Different from texture size (270x280)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            // Source rect should still be the full texture
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 0, y: 0, w: 270, h: 280)) ?? true)
            // Target should be positioned based on sprite size (100x50), not texture size (270x280)
            // With default anchor point (0.5, 0.5), sprite should be centered at position
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 550, y: 1275)) ?? false)     // 600-50, 1300-25
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 650, y: 1275)) ?? false)    // 600+50, 1300-25  
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 550, y: 1325)) ?? false)  // 600-50, 1300+25
        }

        @Test
        func sizeDiffersFromTextureSizeAndNonCenteredAnchorPoint() async throws {
            sprite.position = Point(x: 600, y: 1300)
            sprite.size = Size(width: 100, height: 50) // Different from texture size (270x280)
            sprite.anchorPoint = Point(x: 0, y: 1) // Top-right corner

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            // Source rect should still be the full texture
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 0, y: 0, w: 270, h: 280)) ?? true)
            // Target should be positioned based on sprite size (100x50) with anchor at top-right
            // Anchor (0, 1) means position is at top-right, so sprite extends down and right
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 600, y: 1250)) ?? false)    // 600+0, 1300-50
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 700, y: 1250)) ?? false)   // 600+100, 1300-50
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 600, y: 1300)) ?? false) // 600+0, 1300+0
        }
    }

    @MainActor
    class AtlasTransformationRenderTests {
        let mockRenderer: MockRenderer
        let mockTexture: UnsafeMutablePointer<SDL_Texture>
        let baseTexture: Texture
        var sourceRect: SDL_FRect?
        var targetTopLeft: SDL_FPoint?
        var targetTopRight: SDL_FPoint?
        var targetBottomLeft: SDL_FPoint?

        init() {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 512, height: 512) // Atlas texture
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            sdl = mockSDL

            mockRenderer = MockRenderer()
            mockTexture = createMockTexture(width: 512, height: 512)
            baseTexture = Texture(path: "atlas.png")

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

        func createAtlasTexture(
            frame: Rect,
            targetSize: Size,
            rotated: Bool = false,
            spriteSourceSize: Rect? = nil
        ) -> Texture {
            return Texture(
                texture: baseTexture,
                frame: frame,
                targetSize: targetSize,
                rotated: rotated,
                trimOffset: spriteSourceSize?.origin ?? .zero
            )
        }

        @Test
        func rendersUnrotatedUntrimmedFrame() async throws {
            // Simple atlas frame extraction - no transformations
            let atlasTexture = createAtlasTexture(
                frame: Rect(x: 100, y: 200, width: 64, height: 48),
                targetSize: Size(width: 64, height: 48),
                rotated: false
            )
            let sprite = SpriteNode(texture: atlasTexture)
            sprite.position = Point(x: 300, y: 400)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            // Source should match the frame rectangle in atlas
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 100, y: 200, w: 64, h: 48)) ?? false)
            // Target should be positioned based on sprite size with no transformations
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 268, y: 376)) ?? false)    // 300-32, 400-24
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 332, y: 376)) ?? false)   // 300+32, 400-24
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 268, y: 424)) ?? false) // 300-32, 400+24
        }

        @Test
        func rendersUnrotatedUntrimmedFrameWithCustomSize() async throws {
            // Simple atlas frame extraction - no transformations
            let atlasTexture = createAtlasTexture(
                frame: Rect(x: 100, y: 200, width: 64, height: 48),
                targetSize: Size(width: 64, height: 48),
                rotated: false
            )
            let sprite = SpriteNode(texture: atlasTexture)
            sprite.position = Point(x: 300, y: 400)
            sprite.size = Size(width: 128, height: 200)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            // Source should match the frame rectangle in atlas
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 100, y: 200, w: 64, h: 48)) ?? false)
            // Target should be positioned based on sprite size with no transformations
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 236, y: 300)) ?? false)    // 300-64, 400-100
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 364, y: 300)) ?? false)   // 300+64, 400-100
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 236, y: 500)) ?? false) // 300-64, 400+100
        }

        @Test
        func rendersRotatedUntrimmedFrame() async throws {
            // Atlas frame rotated 90 degrees but not trimmed
            let atlasTexture = createAtlasTexture(
                frame: Rect(x: 100, y: 200, width: 48, height: 64), // Frame is rotated (width/height swapped)
                targetSize: Size(width: 64, height: 48), // Original sprite size
                rotated: true
            )
            let sprite = SpriteNode(texture: atlasTexture)
            sprite.position = Point(x: 300, y: 400)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            // Source should match the rotated frame rectangle in atlas
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 100, y: 200, w: 48, h: 64)) ?? false)
            // Target should account for 90-degree rotation transformation
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 268, y: 424)) ?? false)    // 300-32, 400+24
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 268, y: 376)) ?? false)   // 300-32, 400-24
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 332, y: 424)) ?? false) // 300+32, 400+24
        }

        @Test
        func rendersRotatedUntrimmedFrameWithCustomSize() async throws {
            // Atlas frame rotated 90 degrees but not trimmed
            let atlasTexture = createAtlasTexture(
                frame: Rect(x: 100, y: 200, width: 48, height: 64), // Frame is rotated (width/height swapped)
                targetSize: Size(width: 64, height: 48), // Original sprite size
                rotated: true
            )
            let sprite = SpriteNode(texture: atlasTexture)
            sprite.position = Point(x: 300, y: 400)
            sprite.size = Size(width: 128, height: 200)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            // Source should match the rotated frame rectangle in atlas
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 100, y: 200, w: 48, h: 64)) ?? false)
            // Target should account for 90-degree rotation transformation
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 236, y: 500)) ?? false)    // 300-64, 400+100
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 236, y: 300)) ?? false)   // 300-64, 400-100
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 364, y: 500)) ?? false) // 300+64, 400+100
        }

        @Test  
        func rendersUnrotatedTrimmedFrame() async throws {
            // Atlas frame with trimming but no rotation
            let atlasTexture = createAtlasTexture(
                frame: Rect(x: 100, y: 200, width: 48, height: 32), // Trimmed size
                targetSize: Size(width: 64, height: 48), // Original sprite size
                rotated: false,
                spriteSourceSize: Rect(x: 2, y: 10, width: 48, height: 32) // Trimmed area position
            )
            let sprite = SpriteNode(texture: atlasTexture)
            sprite.position = Point(x: 300, y: 400)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            // Source should match the trimmed frame rectangle in atlas
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 100, y: 200, w: 48, h: 32)) ?? false)
            // Target should account for trimming translation offset
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 270, y: 386)) ?? false)    // 300-32+2, 400-24+10
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 318, y: 386)) ?? false)   // 300+32-14, 400-24+10
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 270, y: 418)) ?? false) // 300-32+2, 400+24-6
        }

        @Test
        func rendersUnrotatedTrimmedFrameWithCustomSize() async throws {
            // Atlas frame with trimming but no rotation
            let atlasTexture = createAtlasTexture(
                frame: Rect(x: 100, y: 200, width: 48, height: 32), // Trimmed size
                targetSize: Size(width: 64, height: 48), // Original sprite size
                rotated: false,
                spriteSourceSize: Rect(x: 2, y: 10, width: 48, height: 32) // Trimmed area position
            )
            let sprite = SpriteNode(texture: atlasTexture)
            sprite.position = Point(x: 300, y: 400)
            sprite.size = Size(width: 128, height: 192)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            // Source should match the trimmed frame rectangle in atlas
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 100, y: 200, w: 48, h: 32)) ?? false)
            // Target should account for trimming translation offset
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 240, y: 344)) ?? false)    // 300-64+4, 400-96+40
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 336, y: 344)) ?? false)   // 300+64-28, 400-96+40
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 240, y: 472)) ?? false) // 300-64+4, 400+96-24
        }

        @Test
        func rendersRotatedAndTrimmedAtlasSprite() async throws {
            // Atlas frame with both rotation and trimming
            let atlasTexture = createAtlasTexture(
                frame: Rect(x: 100, y: 200, width: 32, height: 48), // Rotated and trimmed size
                targetSize: Size(width: 64, height: 48), // Original sprite size
                rotated: true,
                spriteSourceSize: Rect(x: 8, y: 8, width: 48, height: 32) // Trimmed area position
            )
            let sprite = SpriteNode(texture: atlasTexture)
            sprite.position = Point(x: 300, y: 400)

            sprite.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            // Source should match the rotated and trimmed frame rectangle in atlas
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 100, y: 200, w: 32, h: 48)) ?? false)
            // Target should account for both rotation and trimming transformations combined
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 276, y: 416)) ?? false)    
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 276, y: 384)) ?? false)   
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 324, y: 416)) ?? false) 
        }
    }
}

// MARK: - Mock Helpers for SpriteNode Atlas Testing  
private func createMockAtlasForSpriteTests(frameNames: [String]) -> TextureAtlas {
    // Create mock atlas data and load it through the regular TextureAtlas init
    let atlasData = createMockAtlasDataForSprites(frameNames: frameNames)
    
    let mockSDL = sdl as! MockSDL
    given(mockSDL).loadFile(at: .value("sprite_atlas.json")).willReturn(atlasData)
    given(mockSDL).loadImage(at: .value("sprite_atlas.png")).willReturn(createMockSurface(width: 512, height: 512))
    
    return TextureAtlas(path: "sprite_atlas.json")
}

private func createMockAtlasDataForSprites(frameNames: [String]) -> Data {
    var frames: [String: Any] = [:]
    for frameName in frameNames {
        frames[frameName] = [
            "frame": ["x": 0, "y": 0, "w": 32, "h": 32],
            "rotated": false,
            "trimmed": true,
            "spriteSourceSize": ["x": 0, "y": 0, "w": 40, "h": 42],
            "sourceSize": ["w": 40, "h": 42]
        ]
    }
    
    let atlasDefinition: [String: Any] = [
        "meta": [
            "app": "https://www.codeandweb.com/texturepacker",
            "version": "1.0",
            "image": "sprite_atlas.png"
        ],
        "frames": frames
    ]
    
    return try! JSONSerialization.data(withJSONObject: atlasDefinition, options: [])
}
