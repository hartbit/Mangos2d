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
            let texture = createTestTexture(width: 100, height: 50)
            let sprite = SpriteNode(texture: texture)

            #expect(sprite.anchorPoint.x.isApproximatelyEqual(to: 0.5))
            #expect(sprite.anchorPoint.y.isApproximatelyEqual(to: 0.5))
            #expect(sprite.size.width.isApproximatelyEqual(to: 100))
            #expect(sprite.size.height.isApproximatelyEqual(to: 50))
        }

        @Test
        func usesTargetSizeWhenPresent() async throws {
            let baseTexture = createTestTexture(width: 100, height: 50)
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
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 120, height: 80)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            sdl = mockSDL

            let sprite = SpriteNode(textureAtPath: "test_image.png")

            #expect(sprite.size.width.isApproximatelyEqual(to: 120))
            #expect(sprite.size.height.isApproximatelyEqual(to: 80))
        }
        
        @Test
        func spriteFrameNamedInitializer() async throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            sdl = mockSDL

            let baseTexture = createTestTexture(width: 200, height: 150)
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
        var sourceRect: SDL_FRect?
        var targetTopLeft: SDL_FPoint?
        var targetTopRight: SDL_FPoint?
        var targetBottomLeft: SDL_FPoint?

        init() {
            mockRenderer = MockRenderer()
            mockTexture = createMockTexture(width: 270, height: 280)
            sprite = SpriteNode(texture: createTestTexture(width: 270, height: 280))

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
    }

    @MainActor
    final class SpriteFrameTransformationRenderTests {
        let mockRenderer: MockRenderer
        let mockTexture: UnsafeMutablePointer<SDL_Texture>
        let baseTexture: Texture
        var sourceRect: SDL_FRect?
        var targetTopLeft: SDL_FPoint?
        var targetTopRight: SDL_FPoint?
        var targetBottomLeft: SDL_FPoint?

        init() {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            sdl = mockSDL

            mockRenderer = MockRenderer()
            mockTexture = createMockTexture(width: 512, height: 512)
            baseTexture = createTestTexture(width: 512, height: 512)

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

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            // Source should match the frame rectangle in spriteSheet
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 100, y: 200, w: 64, h: 48)) ?? false)
            // Target should be positioned based on sprite size with no transformations
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 268, y: 376)) ?? false)    // 300-32, 400-24
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 332, y: 376)) ?? false)   // 300+32, 400-24
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 268, y: 424)) ?? false) // 300-32, 400+24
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

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            // Source should match the rotated frame rectangle
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 100, y: 200, w: 48, h: 64)) ?? false)
            // Target should account for 90-degree rotation transformation
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 268, y: 424)) ?? false)    // 300-32, 400+24
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 268, y: 376)) ?? false)   // 300-32, 400-24
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 332, y: 424)) ?? false) // 300+32, 400+24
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

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            // Source should match the trimmed frame rectangle
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 100, y: 200, w: 48, h: 32)) ?? false)
            // Target should account for trimming translation offset
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 270, y: 386)) ?? false)    // 300-32+2, 400-24+10
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 318, y: 386)) ?? false)   // 300+32-14, 400-24+10
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 270, y: 418)) ?? false) // 300-32+2, 400+24-6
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

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            // Source should match the rotated and trimmed frame rectangle
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 100, y: 200, w: 32, h: 48)) ?? false)
            // Target should account for both rotation and trimming transformations combined
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 270, y: 418)) ?? false)
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 270, y: 386)) ?? false)
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 318, y: 418)) ?? false) 
        }
    }
}

