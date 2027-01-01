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
            
            let label = try LabelNode(ttfFontAtPath: "test.ttf")
            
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
    struct FailedRenderTests {
        @Test
        func skipsTheTextUntilItChanges() async throws {
            given(mockSDL).closeFont(.any).willReturn()
            given(mockSDL).getFontLineSkip(.any).willReturn(20)
            given(mockSDL).setFontLineSkip(.any, .any).willReturn()
            given(mockSDL).setFontWrapAlignment(.any, .any).willReturn()
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)
            given(mockSDL).renderFont(.any, text: .any, color: .any, wrapWidth: .any)
                .willThrow(SDLError(message: "Too big"))
            let renderer = MockRenderer()
            let label = LabelNode(ttfFont: createMockFont())

            label.text = "First"
            label.render(with: renderer)
            label.render(with: renderer)
            verify(mockSDL).renderFont(.any, text: .any, color: .any, wrapWidth: .any).called(1)

            label.text = "Second"
            label.render(with: renderer)
            verify(mockSDL).renderFont(.any, text: .any, color: .any, wrapWidth: .any).called(2)
            verify(renderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(0)
        }
    }

    @MainActor
    class RenderTests {
        let mockRenderer: MockRenderer
        let mockTexture: UnsafeMutablePointer<SDL_Texture>
        let mockSurface: UnsafeMutablePointer<SDL_Surface>
        let label: LabelNode
        var capturedVertices: [SDL_Vertex]?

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
            given(mockRenderer)
                .renderGeometry(texture: .any, vertices: .any, indices: .any)
                .willProduce({ [weak self] texture, vertices, indices in
                    guard let self else { return }
                    self.capturedVertices = Array(vertices)
                })

            given(mockSDL).setFontLineSkip(.any, .any).willReturn()
            given(mockSDL).setFontWrapAlignment(.any, .any).willReturn()
            given(mockSDL).renderFont(.any, text: .any, color: .any, wrapWidth: .any).willReturn(mockSurface)
        }

        @Test
        func textureCanBeCreatedAfterTheLabelIsGone() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)
            var temporaryLabel: LabelNode? = LabelNode(ttfFont: createMockFont())
            temporaryLabel?.text = "Test"
            let texture = try #require(temporaryLabel?.renderComponents[0].texture)
            temporaryLabel = nil

            #expect(texture.sdlTexture(with: mockRenderer) == mockTexture)
            verify(mockSDL).renderFont(.any, text: .value("Test"), color: .any, wrapWidth: .any).called(1)
        }

        @Test
        func rendersWithCustomColor() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)

            let customColor = Color(red: 0.8, green: 0.6, blue: 0.4, alpha: 1.0)
            label.color = customColor
            label.text = "Test"
            label.position = Point(x: 100, y: 200)

            label.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            #expect(capturedVertices?.count == 4)
            // All vertices should have white with full alpha (no inherited alpha)
            let expectedColor = SDL_FColor(r: 1.0, g: 1.0, b: 1.0, a: 1.0)
            for vertex in capturedVertices ?? [] {
                #expect(vertex.color.isApproximatelyEqual(to: expectedColor))
            }
        }

        @Test
        func rendersWithDefaultBlackColor() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)

            label.text = "Test"
            label.position = Point(x: 100, y: 200)

            label.render(with: mockRenderer)

            #expect(capturedVertices?.count == 4)
            // All vertices should have white with full alpha
            let expectedColor = SDL_FColor(r: 1.0, g: 1.0, b: 1.0, a: 1.0)
            for vertex in capturedVertices ?? [] {
                #expect(vertex.color.isApproximatelyEqual(to: expectedColor))
            }
        }

        @Test
        func setsVertexAlphaWithInheritedAlpha() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)

            label.alpha = 0.7
            label.text = "Test"
            label.position = Point(x: 100, y: 200)

            label.render(with: mockRenderer)

            #expect(capturedVertices?.count == 4)
            // All vertices should have white color with inherited alpha
            let expectedColor = SDL_FColor(r: 1.0, g: 1.0, b: 1.0, a: 0.7)
            for vertex in capturedVertices ?? [] {
                #expect(vertex.color.isApproximatelyEqual(to: expectedColor))
            }
        }

        @Test
        func setsVertexAlphaWithParentInheritedAlpha() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(.zero)

            let parent = Node()
            parent.alpha = 0.5
            label.alpha = 0.8
            label.text = "Test"
            label.position = Point(x: 100, y: 200)

            parent.addChild(label)
            label.render(with: mockRenderer)

            #expect(capturedVertices?.count == 4)
            // All vertices should have white color with combined inherited alpha (0.5 * 0.8 = 0.4)
            let expectedColor = SDL_FColor(r: 1.0, g: 1.0, b: 1.0, a: 0.4)
            for vertex in capturedVertices ?? [] {
                #expect(vertex.color.isApproximatelyEqual(to: expectedColor))
            }
        }

        @Test
        func positionWithCenteredAnchor() async throws {
            given(mockSDL).getFontStringSize(.any, text: .value("Test"), wrapWidth: .value(nil)).willReturn(Size(width: 100, height: 30))

            label.text = "Test"
            label.position = Point(x: 300, y: 400)
            label.anchorPoint = Point(x: 0.5, y: 0.5)

            label.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            try #require(capturedVertices?.count == 4)
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 250, y: 385)) ?? false) // topLeft
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 350, y: 385)) ?? false) // topRight
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 350, y: 415)) ?? false) // bottomRight
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 250, y: 415)) ?? false) // bottomLeft
        }

        @Test
        func positionWithTopLeftAnchor() async throws {
            given(mockSDL).getFontStringSize(.any, text: .value("Test"), wrapWidth: .value(nil)).willReturn(Size(width: 100, height: 30))

            label.text = "Test"
            label.position = Point(x: 300, y: 400)
            label.anchorPoint = Point(x: 0, y: 1)

            label.render(with: mockRenderer)

            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(1)
            try #require(capturedVertices?.count == 4)
            #expect(capturedVertices?[0].position.isApproximatelyEqual(to: SDL_FPoint(x: 300, y: 370)) ?? false) // topLeft
            #expect(capturedVertices?[1].position.isApproximatelyEqual(to: SDL_FPoint(x: 400, y: 370)) ?? false) // topRight
            #expect(capturedVertices?[2].position.isApproximatelyEqual(to: SDL_FPoint(x: 400, y: 400)) ?? false) // bottomRight
            #expect(capturedVertices?[3].position.isApproximatelyEqual(to: SDL_FPoint(x: 300, y: 400)) ?? false) // bottomLeft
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
        func destroysSurfaceOnceUploaded() async throws {
            given(mockSDL).getFontStringSize(.any, text: .any, wrapWidth: .any).willReturn(Size(width: 40, height: 20))
            label.text = "Test"

            label.render(with: mockRenderer)
            label.render(with: mockRenderer)

            verify(mockSDL).destroySurface(.value(mockSurface)).called(1)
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
            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(2)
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
            verify(mockRenderer).renderGeometry(texture: .any, vertices: .any, indices: .any).called(2)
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

    @MainActor
    struct LineBreakingTests {
        init() {
            given(mockSDL).loadImage(at: .any).willReturn(createMockSurface())
            given(mockSDL).destroySurface(.any).willReturn()
        }

        @Test
        func singleLineTextProducesRenderComponentsAndNonZeroSize() throws {
            let font = try BMFont(text: """
                info face="Test" size=20 bold=0 italic=0 unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=0,0
                common lineHeight=30 base=24 scaleW=128 scaleH=128 pages=1 packed=0
                page id=0 file="test.png"
                chars count=3
                char id=65 x=0 y=0 width=20 height=20 xoffset=0 yoffset=0 xadvance=22 page=0 chnl=15 letter="A"
                char id=66 x=20 y=0 width=20 height=20 xoffset=0 yoffset=0 xadvance=22 page=0 chnl=15 letter="B"
                char id=67 x=40 y=0 width=20 height=20 xoffset=0 yoffset=0 xadvance=22 page=0 chnl=15 letter="C"
                """, dir: "/")
            let label = LabelNode(bmFont: font)
            label.text = "ABC"

            #expect(label.renderComponents.count == 3)
            #expect(label.size.width > 0)
            #expect(label.size.height > 0)
        }

        /// The characters of each font are at their own id in the texture, except the invalid character glyph, at 1.
        @Test(arguments: [([-1, 63, 65], [65, 1]), ([63, 65], [65, 63]), ([65], [65])])
        func drawsFallbackForMissingCharacters(ids: [Int], expected: [Double]) throws {
            let chars = ids.map {
                "char id=\($0) x=\(abs($0)) y=0 width=20 height=20 xoffset=0 yoffset=0 xadvance=22 page=0 chnl=15"
            }
            let font = try BMFont(text: """
                info face="Test" size=20 bold=0 italic=0 unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=0,0
                common lineHeight=30 base=24 scaleW=128 scaleH=128 pages=1 packed=0
                page id=0 file="test.png"
                \(chars.joined(separator: "\n"))
                """, dir: "/")
            let label = LabelNode(bmFont: font)
            label.text = "AZ"

            #expect(label.renderComponents.map { $0.spriteFrame?.frame.origin.x } == expected)
        }

        @Test
        func acceptsExtremeAdvanceAndKerning() throws {
            let font = try BMFont(text: """
                info face="Test" size=20 bold=0 italic=0 unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=0,0
                common lineHeight=30 base=24 scaleW=128 scaleH=128 pages=1 packed=0
                page id=0 file="test.png"
                chars count=1
                char id=65 x=0 y=0 width=20 height=20 xoffset=0 yoffset=0 xadvance=32767 page=0 chnl=15 letter="A"
                kernings count=1
                kerning first=65 second=65 amount=32767
                """, dir: "/")
            let label = LabelNode(bmFont: font)
            label.lineSpacing = .max
            label.text = "AA\nA\nA"

            #expect(label.renderComponents.count == 4)
            #expect(label.size.width.isApproximatelyEqual(to: 2 * 32767 + 20))
        }
    }
}
