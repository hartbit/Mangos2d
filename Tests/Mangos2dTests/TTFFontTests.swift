import Testing
import Mockable
import SDLTTF
@testable import Mangos2d

@Suite(.mockSDL)
struct TTFFontTests {
    @MainActor
    struct InitializerTests {
        init() {
            given(sdl).closeFont(.any).willReturn()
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
            given(sdl).closeFont(.any).willReturn()
        }

        @Test
        func returnsSDLFontFamilyName() throws {
            given(sdl).getFontFamilyName(.any).willReturn("Times New Roman")
            let font = createMockFont()
            
            let familyName = font.familyName
            
            #expect(familyName == "Times New Roman")
            verify(sdl).getFontFamilyName(.value(font.sdlFont)).called(1)
        }
    }
    
    @MainActor
    struct SizeTests {
        init() {
            given(sdl).closeFont(.any).willReturn()
        }

        @Test
        func getsSizeFromSDL() throws {
            given(sdl).getFontSize(.any).willReturn(24.0)
            let font = createMockFont()
            
            let size = font.size
            
            #expect(size == 24.0)
            verify(sdl).getFontSize(.value(font.sdlFont)).called(1)
        }
        
        @Test
        func setsSizeToSDL() throws {
            given(sdl).setFontSize(.any, .any).willReturn()
            let font = createMockFont()

            font.size = 18.0
            
            verify(sdl).setFontSize(.value(font.sdlFont), .value(18.0)).called(1)
        }
    }
    
    @MainActor
    class StyleTests {
        init() {
            given(sdl).closeFont(.any).willReturn()
        }

        @Test
        func getsStyleFromSDL() throws {
            given(sdl).getFontStyle(.any).willReturn(UInt32(TTF_STYLE_BOLD))
            let font = createMockFont()
            
            let style = font.style
            
            #expect(style == .bold)
            verify(sdl).getFontStyle(.value(font.sdlFont)).called(1)
        }
        
        @Test
        func setsStyleToSDL() throws {
            given(sdl).setFontStyle(.any, .any).willReturn()
            let font = createMockFont()

            font.style = .italic
            
            verify(sdl).setFontStyle(.value(font.sdlFont), .value(TTF_FontStyleFlags(TTF_STYLE_ITALIC))).called(1)
        }
        
        @Test
        func handlesCombinedStyles() throws {
            given(sdl).getFontStyle(.any).willReturn(TTF_FontStyleFlags(TTF_STYLE_BOLD | TTF_STYLE_ITALIC))
            given(sdl).setFontStyle(.any, .any).willReturn()
            let font = createMockFont()

            let retrievedStyle = font.style
            font.style = [.underlined, .strikethrough]

            #expect(retrievedStyle == [.bold, .italic])
            verify(sdl).getFontStyle(.value(font.sdlFont)).called(1)
            verify(sdl).setFontStyle(.value(font.sdlFont), .value(TTF_FontStyleFlags(TTF_STYLE_UNDERLINE | TTF_STYLE_STRIKETHROUGH))).called(1)
        }
    }

    @MainActor
    struct WithSizeTests {
        init() {
            given(sdl).closeFont(.any).willReturn()
        }

        @Test
        func createsNewFontWithSize() throws {
            let newFontPointer = OpaquePointer(bitPattern: 0x2000)!
            given(sdl).copyFont(.any).willReturn(newFontPointer)
            given(sdl).setFontSize(.any, .any).willReturn()

            let originalFont = createMockFont()
            
            let newFont = originalFont.withSize(20.0)
            
            #expect(newFont.sdlFont == newFontPointer)
            #expect(newFont !== originalFont)
            verify(sdl).copyFont(.value(originalFont.sdlFont)).called(1)
            verify(sdl).setFontSize(.value(newFontPointer), .value(20.0)).called(1)
        }
    }

    @MainActor
    struct WithStyleTests {
        init() {
            given(sdl).closeFont(.any).willReturn()
        }

        @Test
        func createsNewFontWithStyle() throws {
            let newFontPointer = OpaquePointer(bitPattern: 0x2000)!
            given(sdl).copyFont(.any).willReturn(newFontPointer)
            given(sdl).setFontStyle(.any, .any).willReturn()

            let originalFont = createMockFont()

            let newFont = originalFont.withStyle([.bold, .strikethrough])

            #expect(newFont.sdlFont == newFontPointer)
            #expect(newFont !== originalFont)
            verify(sdl).copyFont(.value(originalFont.sdlFont)).called(1)
            verify(sdl).setFontStyle(.value(newFontPointer), .value(TTF_FontStyleFlags(TTF_STYLE_BOLD | TTF_STYLE_STRIKETHROUGH))).called(1)
        }
    }

    @MainActor
    struct CopyTests {
        init() {
            given(sdl).closeFont(.any).willReturn()
        }

        @Test
        func createsCopyOfFont() throws {
            let newFontPointer = OpaquePointer(bitPattern: 0x2000)!
            given(sdl).copyFont(.any).willReturn(newFontPointer)

            let originalFont = createMockFont()
            
            let copiedFont = originalFont.copy()
            
            #expect(copiedFont.sdlFont == newFontPointer)
            #expect(copiedFont !== originalFont)
            verify(sdl).copyFont(.value(originalFont.sdlFont)).called(1)
        }
    }

    @MainActor
    struct ResourceManagementTests {
        init() {
            given(sdl).closeFont(.any).willReturn()
        }

        @Test
        func closesSDLFontOnDeinit() throws {
            let fontPointer = OpaquePointer(bitPattern: 0x1000)!
            
            do {
                let _ = TTFFont(sdlFont: fontPointer, originalFont: nil)
            } // font is deallocated here
            
            verify(sdl).closeFont(.value(fontPointer)).called(1)
        }
        
        @Test
        func multipleInstancesCloseTheirOwnFonts() throws {
            let fontPointer1 = OpaquePointer(bitPattern: 0x1000)!
            let fontPointer2 = OpaquePointer(bitPattern: 0x2000)!
            
            do {
                let _ = TTFFont(sdlFont: fontPointer1, originalFont: nil)
                let _ = TTFFont(sdlFont: fontPointer2, originalFont: nil)
            } // both fonts are deallocated here
            
            verify(sdl).closeFont(.value(fontPointer1)).called(1)
            verify(sdl).closeFont(.value(fontPointer2)).called(1)
        }
    }
}
