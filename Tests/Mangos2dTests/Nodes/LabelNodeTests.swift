import Testing
import SDL
import SDLTTF
import Foundation
import Numerics
import Mockable
@testable import Mangos2d

@Suite(.mockingSDL)
struct LabelNodeTests {
    @MainActor
    struct Initialization {
        init() {
            TTFFontCache.shared.removeAllFonts()
            given(mockSDL).destroySurface(.any).willReturn()
            given(mockSDL).closeFont(.any).willReturn()
        }

        @Test
        func initWithTTFFont() async throws {
            let mockFont = createMockFont()
            given(mockSDL).getFontLineSkip(.any).willReturn(20)
            
            let label = LabelNode(ttfFont: mockFont)
            
            #expect(label.ttfFont === mockFont)
            #expect(label.text == "")
            #expect(label.color == .black)
            #expect(label.anchorPoint.x.isApproximatelyEqual(to: 0.5))
            #expect(label.anchorPoint.y.isApproximatelyEqual(to: 0.5))
            #expect(label.wrapWidth == nil)
            #expect(label.horizontalAlignment == .left)
            #expect(label.lineSpacing == 20)
        }

        @Test
        func initWithTTFontAtPath() async throws {
            let mockFontPointer = OpaquePointer(bitPattern: 0x1000)!
            let mockFontCopy = OpaquePointer(bitPattern: 0x2000)!
            given(mockSDL).openFont(at: .value("test.ttf")).willReturn(mockFontPointer)
            given(mockSDL).copyFont(.any).willReturn(mockFontCopy)
            given(mockSDL).getFontLineSkip(.any).willReturn(24)
            
            let label = LabelNode(ttfFontAtPath: "test.ttf")
            
            #expect(label.ttfFont?.sdlFont == mockFontCopy)
            #expect(label.lineSpacing == 24)
        }
    }

    @MainActor
    struct SizeCalculation {
        let font: TTFFont
        let label: LabelNode
        
        init() {
            given(mockSDL).destroySurface(.any).willReturn()
            given(mockSDL).closeFont(.any).willReturn()
            given(mockSDL).getFontLineSkip(.any).willReturn(20)

            font = createMockFont()
            label = LabelNode(ttfFont: font)
        }

        @Test
        func emptyTextReturnsZeroSize() async throws {
            given(mockSDL).getFontStringSize(.value(font.sdlFont), text: .value(""), wrapWidth: .value(nil)).willReturn(Size.zero)

            let size = label.size

            #expect(size.width.isApproximatelyEqual(to: 0))
            #expect(size.height.isApproximatelyEqual(to: 0))
        }

        @Test
        func sizeRecalculatedAfterTTFFontChange() async throws {
            let newFont = createMockFont()
            given(mockSDL).getFontStringSize(.value(font.sdlFont), text: .any, wrapWidth: .any).willReturn(Size(width: 40, height: 20))
            given(mockSDL).getFontStringSize(.value(newFont.sdlFont), text: .any, wrapWidth: .any).willReturn(Size(width: 120, height: 20))

            label.text = "Text"
            let size1 = label.size

            label.ttfFont = newFont
            let size2 = label.size

            #expect(size1.width.isApproximatelyEqual(to: 40))
            #expect(size2.width.isApproximatelyEqual(to: 120))
        }

        @Test
        func sizeRecalculatedAfterTextChange() async throws {
            given(mockSDL).getFontStringSize(.any, text: .value("Short"), wrapWidth: .value(nil)).willReturn(Size(width: 40, height: 20))
            given(mockSDL).getFontStringSize(.any, text: .value("Much longer text"), wrapWidth: .value(nil)).willReturn(Size(width: 120, height: 20))

            label.text = "Short"
            let size1 = label.size

            label.text = "Much longer text"
            let size2 = label.size

            #expect(size1.width.isApproximatelyEqual(to: 40))
            #expect(size2.width.isApproximatelyEqual(to: 120))
        }

        @Test
        func sizeRecalculatedAfterWrapWidthChange() async throws {
            given(mockSDL).getFontStringSize(.any, text: .value("Text"), wrapWidth: .value(nil)).willReturn(Size(width: 40, height: 20))
            given(mockSDL).getFontStringSize(.any, text: .value("Text"), wrapWidth: .value(200)).willReturn(Size(width: 120, height: 20))

            label.text = "Text"
            let size1 = label.size

            label.wrapWidth = 200
            let size2 = label.size

            #expect(size1.width.isApproximatelyEqual(to: 40))
            #expect(size2.width.isApproximatelyEqual(to: 120))
        }
    }

    @MainActor
    class RenderTests {
        let mockRenderer: MockRenderer
        let mockTexture: UnsafeMutablePointer<SDL_Texture>
        let mockSurface: UnsafeMutablePointer<SDL_Surface>
        let label: LabelNode
        var sourceRect: SDL_FRect?
        var targetTopLeft: SDL_FPoint?
        var targetTopRight: SDL_FPoint?
        var targetBottomLeft: SDL_FPoint?

        init() {
            given(mockSDL).destroyTexture(.any).willReturn()
            given(mockSDL).destroySurface(.any).willReturn()
            given(mockSDL).closeFont(.any).willReturn()
            given(mockSDL).getFontLineSkip(.any).willReturn(20)

            mockRenderer = MockRenderer()
            mockTexture = createMockSDLTexture(width: 100, height: 30)
            mockSurface = createMockSurface(width: 100, height: 30)
            label = LabelNode(ttfFont: createMockFont())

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

            given(mockSDL).setFontLineSkip(.any, .any).willReturn()
            given(mockSDL).setFontWrapAlignment(.any, .any).willReturn()
            given(mockSDL).renderFont(.any, text: .any, color: .any, wrapWidth: .any).willReturn(mockSurface)
        }

        @Test
        func rendersWithCustomColor() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)

            let customColor = Color(red: 0.8, green: 0.6, blue: 0.4, alpha: 1.0)
            label.color = customColor
            label.text = "Test"
            label.position = Point(x: 100, y: 200)

            label.render(with: mockRenderer)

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
        func rendersWithDefaultBlackColor() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)

            label.text = "Test"
            label.position = Point(x: 100, y: 200)

            label.render(with: mockRenderer)

            verify(mockRenderer).setTextureColor(.value(mockTexture), color: .value(Color.black)).called(1)
        }

        @Test
        func setsTextureAlphaWithInheritedAlpha() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)

            label.alpha = 0.7
            label.text = "Test"
            label.position = Point(x: 100, y: 200)

            label.render(with: mockRenderer)

            verify(mockRenderer).setTextureAlpha(.value(mockTexture), alpha: .value(0.7)).called(1)
        }

        @Test
        func setsTextureAlphaWithParentInheritedAlpha() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)

            let parent = Node()
            parent.alpha = 0.5
            label.alpha = 0.8
            label.text = "Test"
            label.position = Point(x: 100, y: 200)

            parent.addChild(label)
            label.render(with: mockRenderer)

            verify(mockRenderer).setTextureAlpha(.value(mockTexture), alpha: .value(0.4)).called(1) // 0.5 * 0.8
        }

        @Test
        func positionWithCenteredAnchor() async throws {
            given(mockSDL).getFontStringSize(.any, text: .value("Test"), wrapWidth: .value(nil)).willReturn(Size(width: 100, height: 30))
            
            label.text = "Test"
            label.position = Point(x: 300, y: 400)
            label.anchorPoint = Point(x: 0.5, y: 0.5)

            label.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 0, y: 0, w: 100, h: 30)) ?? true)
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 250, y: 385)) ?? false)
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 350, y: 385)) ?? false)
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 250, y: 415)) ?? false)
        }

        @Test
        func positionWithTopLeftAnchor() async throws {
            given(mockSDL).getFontStringSize(.any, text: .value("Test"), wrapWidth: .value(nil)).willReturn(Size(width: 100, height: 30))
            
            label.text = "Test"
            label.position = Point(x: 300, y: 400)
            label.anchorPoint = Point(x: 0, y: 1)

            label.render(with: mockRenderer)

            verify(mockRenderer).renderTexture(
                .value(mockTexture),
                sourceRect: .any,
                targetTopLeft: .any,
                targetTopRight: .any,
                targetBottomLeft: .any
            ).called(1)
            #expect(sourceRect?.isApproximatelyEqual(to: SDL_FRect(x: 0, y: 0, w: 100, h: 30)) ?? true)
            #expect(targetTopLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 300, y: 370)) ?? false)
            #expect(targetTopRight?.isApproximatelyEqual(to: SDL_FPoint(x: 400, y: 370)) ?? false)
            #expect(targetBottomLeft?.isApproximatelyEqual(to: SDL_FPoint(x: 300, y: 400)) ?? false)
        }

        @Test
        func setsLineSpacingBeforeRendering() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)

            label.text = "Test"
            label.lineSpacing = 25
            label.position = Point(x: 100, y: 200)

            label.render(with: mockRenderer)

            verify(mockSDL).setFontLineSkip(.any, .value(25)).called(1)
        }

        @Test
        func setsWrapAlignmentBeforeRendering() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)

            label.text = "Test"
            label.horizontalAlignment = .center
            label.position = Point(x: 100, y: 200)

            label.render(with: mockRenderer)

            verify(mockSDL).setFontWrapAlignment(.any, .value(TTF_HORIZONTAL_ALIGN_CENTER)).called(1)
        }

        @Test
        func rendersTextWithWrapping() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)

            label.text = "Long text that should wrap"
            label.wrapWidth = 150
            label.position = Point(x: 100, y: 200)

            label.render(with: mockRenderer)

            verify(mockSDL).renderFont(.any, text: .value("Long text that should wrap"), color: .value(Color.black), wrapWidth: .value(150)).called(1)
        }

        @Test
        func rendersTextWithoutWrapping() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)

            label.text = "Short text"
            label.wrapWidth = nil
            label.position = Point(x: 100, y: 200)

            label.render(with: mockRenderer)

            verify(mockSDL).renderFont(.any, text: .value("Short text"), color: .value(Color.black), wrapWidth: .value(nil)).called(1)
        }

        @Test
        func textureIsReusedWhenNotDirty() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)

            label.text = "Test"
            label.position = Point(x: 100, y: 200)

            // First render
            label.render(with: mockRenderer)
            
            // Second render without changes
            label.render(with: mockRenderer)

            // Should only create texture once
            verify(mockRenderer).createTexture(from: .any).called(1)
            // But should render twice
            verify(mockRenderer).renderTexture(.any, sourceRect: .any, targetTopLeft: .any, targetTopRight: .any, targetBottomLeft: .any).called(2)
        }

        @Test
        func textureIsRecreatedWhenTextureIsDirty() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)

            label.text = "Test"
            label.position = Point(x: 100, y: 200)

            // First render
            label.render(with: mockRenderer)
            
            // Change text to make texture dirty
            label.text = "Changed"
            
            // Second render
            label.render(with: mockRenderer)

            // Should create texture twice
            verify(mockRenderer).createTexture(from: .any).called(2)
            verify(mockRenderer).renderTexture(.any, sourceRect: .any, targetTopLeft: .any, targetTopRight: .any, targetBottomLeft: .any).called(2)
        }
    }

    @MainActor
    struct HorizontalAlignmentTests {
        @Test
        func leftAlignment() async throws {
            let alignment = LabelNode.HorizontalAlignment.left
            #expect(alignment.ttfAlignment == TTF_HORIZONTAL_ALIGN_LEFT)
        }

        @Test
        func centerAlignment() async throws {
            let alignment = LabelNode.HorizontalAlignment.center
            #expect(alignment.ttfAlignment == TTF_HORIZONTAL_ALIGN_CENTER)
        }

        @Test
        func rightAlignment() async throws {
            let alignment = LabelNode.HorizontalAlignment.right
            #expect(alignment.ttfAlignment == TTF_HORIZONTAL_ALIGN_RIGHT)
        }
    }
}
