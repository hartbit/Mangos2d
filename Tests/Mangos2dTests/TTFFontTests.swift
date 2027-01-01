import Testing
import Mockable
import SDLTTF
@testable import Mangos2d

@Suite(.mockingSDL)
struct TTFFontTests {
    @MainActor
    struct InitializerTests {
        init() {
            given(mockSDL).closeFont(.any).willReturn()
        }

        @Test
        func initializesWithSDLFont() throws {
            let fontPointer = OpaquePointer(bitPattern: 0x1000)!

            let font = TTFFont(sdlFont: fontPointer, originalFont: nil)

            #expect(font.sdlFont == fontPointer)
        }

        @Test
        func initializesWithOriginalFontReference() throws {
            let fontPointer = OpaquePointer(bitPattern: 0x1000)!
            let originalFont = createMockFont()

            let font = TTFFont(sdlFont: fontPointer, originalFont: originalFont)

            #expect(font.sdlFont == fontPointer)
        }
    }
    
    @MainActor
    struct FamilyNameTests {
        init() {
            given(mockSDL).closeFont(.any).willReturn()
        }

        @Test
        func returnsSDLFontFamilyName() throws {
            given(mockSDL).getFontFamilyName(.any).willReturn("Times New Roman")
            let font = createMockFont()
            
            let familyName = font.familyName
            
            #expect(familyName == "Times New Roman")
            verify(mockSDL).getFontFamilyName(.value(font.sdlFont)).called(1)
        }

        @Test
        func isNilWhenFontHasNone() throws {
            given(mockSDL).getFontFamilyName(.any).willReturn(nil)

            #expect(createMockFont().familyName == nil)
        }
    }
    
    @MainActor
    struct SizeTests {
        init() {
            given(mockSDL).closeFont(.any).willReturn()
        }

        @Test
        func getsSizeFromSDL() throws {
            given(mockSDL).getFontSize(.any).willReturn(24.0)
            let font = createMockFont()
            
            let size = font.size
            
            #expect(size == 24.0)
            verify(mockSDL).getFontSize(.value(font.sdlFont)).called(1)
        }
        
        @Test
        func setsSizeToSDL() throws {
            given(mockSDL).setFontSize(.any, .any).willReturn()
            let font = createMockFont()

            font.size = 18.0
            
            verify(mockSDL).setFontSize(.value(font.sdlFont), .value(18.0)).called(1)
        }
    }
    
    // Exit tests aren't available on Android.
    #if !os(Android)
    struct InvalidSizeTests {
        @Test(arguments: [0, -1, .nan, .infinity] as [Float])
        func crashes(size: Float) async {
            let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) { [size = size as Float] in
                TTFFont(sdlFont: OpaquePointer(bitPattern: 0x1000)!, originalFont: nil).size = size
            }
            expectMessage("The font size must be finite and greater than 0, but was \(size)", in: result)
        }

        @Test
        func namesASizeThatSDLRefuses() async {
            let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
                _ = TTF_Init()
                TTFFont.fpsFont(size: 10).size = 1_000_000
            }
            expectMessage("Can't set the font size to 1000000.0", in: result)
        }
    }
    #endif

    @MainActor
    class StyleTests {
        init() {
            given(mockSDL).closeFont(.any).willReturn()
        }

        @Test
        func getsStyleFromSDL() throws {
            given(mockSDL).getFontStyle(.any).willReturn(UInt32(TTF_STYLE_BOLD))
            let font = createMockFont()
            
            let style = font.style
            
            #expect(style == .bold)
            verify(mockSDL).getFontStyle(.value(font.sdlFont)).called(1)
        }
        
        @Test
        func setsStyleToSDL() throws {
            given(mockSDL).setFontStyle(.any, .any).willReturn()
            let font = createMockFont()

            font.style = .italic
            
            verify(mockSDL).setFontStyle(.value(font.sdlFont), .value(TTF_FontStyleFlags(TTF_STYLE_ITALIC))).called(1)
        }
        
        @Test
        func handlesCombinedStyles() throws {
            given(mockSDL).getFontStyle(.any).willReturn(TTF_FontStyleFlags(TTF_STYLE_BOLD | TTF_STYLE_ITALIC))
            given(mockSDL).setFontStyle(.any, .any).willReturn()
            let font = createMockFont()

            let retrievedStyle = font.style
            font.style = [.underlined, .strikethrough]

            #expect(retrievedStyle == [.bold, .italic])
            verify(mockSDL).getFontStyle(.value(font.sdlFont)).called(1)
            verify(mockSDL).setFontStyle(.value(font.sdlFont), .value(TTF_FontStyleFlags(TTF_STYLE_UNDERLINE | TTF_STYLE_STRIKETHROUGH))).called(1)
        }
    }

    @MainActor
    struct WithSizeTests {
        init() {
            given(mockSDL).closeFont(.any).willReturn()
        }

        @Test
        func createsNewFontWithSize() throws {
            let newFontPointer = OpaquePointer(bitPattern: 0x2000)!
            given(mockSDL).copyFont(.any).willReturn(newFontPointer)
            given(mockSDL).setFontSize(.any, .any).willReturn()

            let originalFont = createMockFont()
            
            let newFont = originalFont.withSize(20.0)
            
            #expect(newFont.sdlFont == newFontPointer)
            #expect(newFont !== originalFont)
            verify(mockSDL).copyFont(.value(originalFont.sdlFont)).called(1)
            verify(mockSDL).setFontSize(.value(newFontPointer), .value(20.0)).called(1)
        }
    }

    @MainActor
    struct WithStyleTests {
        init() {
            given(mockSDL).closeFont(.any).willReturn()
        }

        @Test
        func createsNewFontWithStyle() throws {
            let newFontPointer = OpaquePointer(bitPattern: 0x2000)!
            given(mockSDL).copyFont(.any).willReturn(newFontPointer)
            given(mockSDL).setFontStyle(.any, .any).willReturn()

            let originalFont = createMockFont()

            let newFont = originalFont.withStyle([.bold, .strikethrough])

            #expect(newFont.sdlFont == newFontPointer)
            #expect(newFont !== originalFont)
            verify(mockSDL).copyFont(.value(originalFont.sdlFont)).called(1)
            verify(mockSDL).setFontStyle(.value(newFontPointer), .value(TTF_FontStyleFlags(TTF_STYLE_BOLD | TTF_STYLE_STRIKETHROUGH))).called(1)
        }
    }

    @MainActor
    struct CopyTests {
        init() {
            given(mockSDL).closeFont(.any).willReturn()
        }

        @Test
        func createsCopyOfFont() throws {
            let newFontPointer = OpaquePointer(bitPattern: 0x2000)!
            given(mockSDL).copyFont(.any).willReturn(newFontPointer)

            let originalFont = createMockFont()
            
            let copiedFont = originalFont.copy()
            
            #expect(copiedFont.sdlFont == newFontPointer)
            #expect(copiedFont !== originalFont)
            verify(mockSDL).copyFont(.value(originalFont.sdlFont)).called(1)
        }
    }

    @MainActor
    struct ResourceManagementTests {
        init() {
            given(mockSDL).closeFont(.any).willReturn()
        }

        @Test
        func closesSDLFontOnDeinit() throws {
            let fontPointer = OpaquePointer(bitPattern: 0x1000)!
            
            do {
                let _ = TTFFont(sdlFont: fontPointer, originalFont: nil)
            } // font is deallocated here
            
            verify(mockSDL).closeFont(.value(fontPointer)).called(1)
        }
        
        @Test
        func multipleInstancesCloseTheirOwnFonts() throws {
            let fontPointer1 = OpaquePointer(bitPattern: 0x1000)!
            let fontPointer2 = OpaquePointer(bitPattern: 0x2000)!
            
            do {
                let _ = TTFFont(sdlFont: fontPointer1, originalFont: nil)
                let _ = TTFFont(sdlFont: fontPointer2, originalFont: nil)
            } // both fonts are deallocated here
            
            verify(mockSDL).closeFont(.value(fontPointer1)).called(1)
            verify(mockSDL).closeFont(.value(fontPointer2)).called(1)
        }
    }
}
