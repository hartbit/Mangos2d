import Testing
import Mockable
import SDL
import SDLTTF
@testable import Mangos2d

@MainActor
@Suite(.mockingSDL)
struct TTFFontCacheTests {
    @Test
    func sharedInstanceIsSingleton() throws {
        let cache1 = TTFFontCache.shared
        let cache2 = TTFFontCache.shared
        #expect(cache1 === cache2)
    }

    @MainActor
    struct AddFontAtPathTests {
        init() {
            TTFFontCache.shared.removeAllFonts()
            given(mockSDL).closeFont(.any).willReturn()
        }

        @Test
        func loadsNewFont() throws {
            let mockFontPointer1 = OpaquePointer(bitPattern: 0x1000)!
            let mockFontPointer2 = OpaquePointer(bitPattern: 0x2000)!
            given(mockSDL).openFont(at: .any).willReturn(mockFontPointer1)
            given(mockSDL).copyFont(.any).willReturn(mockFontPointer2)

            let font = try TTFFontCache.shared.addFont(atPath: "test.ttf")

            verify(mockSDL).openFont(at: .value("test.ttf")).called(1)
            verify(mockSDL).copyFont(.value(mockFontPointer1)).called(1)
            #expect(font.sdlFont == mockFontPointer2)
        }

        @Test
        func returnsCopyOfCachedFont() throws {
            let originalFontPointer = OpaquePointer(bitPattern: 0x1000)!
            let fontPointerCopy1 = OpaquePointer(bitPattern: 0x2000)!
            let fontPointerCopy2 = OpaquePointer(bitPattern: 0x3000)!
            given(mockSDL).openFont(at: .any).willReturn(originalFontPointer)
            var calls = 0
            given(mockSDL).copyFont(.any).willProduce { _ in
                defer { calls += 1 }
                return calls == 0 ? fontPointerCopy1 : fontPointerCopy2
            }

            let font1 = try TTFFontCache.shared.addFont(atPath: "test.ttf")
            let font2 = try TTFFontCache.shared.addFont(atPath: "test.ttf")

            verify(mockSDL).openFont(at: .value("test.ttf")).called(1)
            verify(mockSDL).copyFont(.value(originalFontPointer)).called(2)
            #expect(font1.sdlFont == fontPointerCopy1)
            #expect(font2.sdlFont == fontPointerCopy2)
        }

        @Test
        func differentPathsLoadsMultipleFonts() throws {
            let originalFontPointer1 = OpaquePointer(bitPattern: 0x1000)!
            let originalFontPointer2 = OpaquePointer(bitPattern: 0x2000)!
            let fontPointer1Copy = OpaquePointer(bitPattern: 0x3000)!
            let fontPointer2Copy = OpaquePointer(bitPattern: 0x4000)!
            given(mockSDL).openFont(at: .value("font1.ttf")).willReturn(originalFontPointer1)
            given(mockSDL).openFont(at: .value("font2.ttf")).willReturn(originalFontPointer2)
            given(mockSDL).copyFont(.value(originalFontPointer1)).willReturn(fontPointer1Copy)
            given(mockSDL).copyFont(.value(originalFontPointer2)).willReturn(fontPointer2Copy)

            let font1 = try TTFFontCache.shared.addFont(atPath: "font1.ttf")
            let font2 = try TTFFontCache.shared.addFont(atPath: "font2.ttf")

            verify(mockSDL).openFont(at: .value("font1.ttf")).called(1)
            verify(mockSDL).openFont(at: .value("font2.ttf")).called(1)
            verify(mockSDL).copyFont(.value(originalFontPointer1)).called(1)
            verify(mockSDL).copyFont(.value(originalFontPointer2)).called(1)
            #expect(font1.sdlFont == fontPointer1Copy)
            #expect(font2.sdlFont == fontPointer2Copy)
        }
    }

    @MainActor
    struct FontForKeyTests {
        init() {
            TTFFontCache.shared.removeAllFonts()
            given(mockSDL).closeFont(.any).willReturn()
        }

        @Test
        func returnsNilForNonexistentFont() throws {
            let font = TTFFontCache.shared.font(forKey: "nonexistent.ttf")

            #expect(font == nil)
        }

        @Test
        func returnsCopyOfCachedFont() throws {
            let originalFontPointer = OpaquePointer(bitPattern: 0x1000)!
            let fontPointerCopy1 = OpaquePointer(bitPattern: 0x2000)!
            let fontPointerCopy2 = OpaquePointer(bitPattern: 0x3000)!
            let fontPointerCopy3 = OpaquePointer(bitPattern: 0x4000)!
            given(mockSDL).openFont(at: .any).willReturn(originalFontPointer)
            var calls = 0
            given(mockSDL).copyFont(.any).willProduce { _ in
                defer { calls += 1 }
                switch calls {
                case 0: return fontPointerCopy1
                case 1: return fontPointerCopy2
                default: return fontPointerCopy3
                }
            }

            let font1 = try TTFFontCache.shared.addFont(atPath: "test.ttf")
            let font2 = TTFFontCache.shared.font(forKey: "test.ttf")
            let font3 = TTFFontCache.shared.font(forKey: "test.ttf")

            verify(mockSDL).openFont(at: .value("test.ttf")).called(1)
            verify(mockSDL).copyFont(.value(originalFontPointer)).called(3)
            #expect(font1.sdlFont == fontPointerCopy1)
            #expect(font2?.sdlFont == fontPointerCopy2)
            #expect(font3?.sdlFont == fontPointerCopy3)
        }
    }

    @MainActor
    struct RemoveFontTests {
        init() {
            TTFFontCache.shared.removeAllFonts()
            given(mockSDL).closeFont(.any).willReturn()
        }

        @Test
        func removesSpecificFont() throws {
            let originalFontPointer = OpaquePointer(bitPattern: 0x1000)!
            let fontPointerCopy = OpaquePointer(bitPattern: 0x2000)!
            given(mockSDL).openFont(at: .any).willReturn(originalFontPointer)
            given(mockSDL).copyFont(.any).willReturn(fontPointerCopy)

            // Add multiple fonts
            var fonts = [
                try TTFFontCache.shared.addFont(atPath: "font1.ttf"),
                try TTFFontCache.shared.addFont(atPath: "font2.ttf"),
            ]

            // Verify both are cached
            #expect(TTFFontCache.shared.font(forKey: "font1.ttf") != nil)
            #expect(TTFFontCache.shared.font(forKey: "font2.ttf") != nil)

            // Remove one font
            TTFFontCache.shared.removeFont(forKey: "font1.ttf")

            // Verify correct font is removed
            #expect(TTFFontCache.shared.font(forKey: "font1.ttf") == nil)
            #expect(TTFFontCache.shared.font(forKey: "font2.ttf") != nil)

            fonts.removeAll()
        }

        @Test
        func worksForNonexistentKey() throws {
            TTFFontCache.shared.removeFont(forKey: "nonexistent.ttf")
        }
    }

    @MainActor
    struct RemoveAllTests {
        init() {
            TTFFontCache.shared.removeAllFonts()
            given(mockSDL).closeFont(.any).willReturn()
        }

        @Test
        func clearsEntireCache() throws {
            let originalFontPointer = OpaquePointer(bitPattern: 0x1000)!
            let fontPointerCopy = OpaquePointer(bitPattern: 0x2000)!
            given(mockSDL).openFont(at: .any).willReturn(originalFontPointer)
            given(mockSDL).copyFont(.any).willReturn(fontPointerCopy)

            // Add multiple fonts
            var fonts = [
                try TTFFontCache.shared.addFont(atPath: "font1.ttf"),
                try TTFFontCache.shared.addFont(atPath: "font2.ttf"),
            ]

            // Verify all are cached
            #expect(TTFFontCache.shared.font(forKey: "font1.ttf") != nil)
            #expect(TTFFontCache.shared.font(forKey: "font2.ttf") != nil)

            // Clear entire cache
            TTFFontCache.shared.removeAllFonts()

            // Verify all are removed
            #expect(TTFFontCache.shared.font(forKey: "font1.ttf") == nil)
            #expect(TTFFontCache.shared.font(forKey: "font2.ttf") == nil)

            fonts.removeAll()
        }

        @Test
        func allowsReloading() throws {
            let originalFontPointer1 = OpaquePointer(bitPattern: 0x1000)!
            let fontPointer1Copy = OpaquePointer(bitPattern: 0x2000)!
            let originalFontPointer2 = OpaquePointer(bitPattern: 0x3000)!
            let fontPointer2Copy = OpaquePointer(bitPattern: 0x4000)!
            var openCalls = 0
            given(mockSDL).openFont(at: .any).willProduce { _ in
                defer { openCalls += 1 }
                return openCalls == 0 ? originalFontPointer1 : originalFontPointer2
            }
            given(mockSDL).copyFont(.value(originalFontPointer1)).willReturn(fontPointer1Copy)
            given(mockSDL).copyFont(.value(originalFontPointer2)).willReturn(fontPointer2Copy)

            // Add font
            _ = try TTFFontCache.shared.addFont(atPath: "test.ttf")

            // Clear cache
            TTFFontCache.shared.removeAllFonts()

            // Should be able to load again
            let newFont = try TTFFontCache.shared.addFont(atPath: "test.ttf")

            // Should have called openFont twice (once before clear, once after)
            verify(mockSDL).openFont(at: .value("test.ttf")).called(2)
            #expect(newFont.sdlFont == fontPointer2Copy)
        }
    }

    @MainActor
    struct WeakReferenceTests {
        init() {
            TTFFontCache.shared.removeAllFonts()
            given(mockSDL).closeFont(.any).willReturn()
        }

        @Test
        func weakReferenceAllowsFontDeallocation() throws {
            let originalFontPointer = OpaquePointer(bitPattern: 0x1000)!
            let fontPointerCopy = OpaquePointer(bitPattern: 0x2000)!
            given(mockSDL).openFont(at: .any).willReturn(originalFontPointer)
            given(mockSDL).copyFont(.any).willReturn(fontPointerCopy)

            // Add font and let it be deallocated
            do {
                _ = try TTFFontCache.shared.addFont(atPath: "test.ttf")
                // Font should be deallocated when leaving this scope
            }

            let retrievedFont = TTFFontCache.shared.font(forKey: "test.ttf")

            #expect(retrievedFont == nil)
            verify(mockSDL).openFont(at: .value("test.ttf")).called(1)
        }
    }

    @MainActor
    struct InvalidFontTests {
        @Test
        func throwsAnErrorWithThePath() {
            TTFFontCache.shared.removeAllFonts()
            given(mockSDL).openFont(at: .any).willThrow(SDLError(message: "Unknown file format"))

            let error = #expect(throws: AssetError.self) { try TTFFontCache.shared.addFont(atPath: "bad.ttf") }
            #expect(error?.description == "bad.ttf: SDL failed: Unknown file format")
            #expect(TTFFontCache.shared.font(forKey: "bad.ttf") == nil)
            #expect(throws: AssetError.self) { try LabelNode(ttfFontAtPath: "bad.ttf") }
        }
    }
}
