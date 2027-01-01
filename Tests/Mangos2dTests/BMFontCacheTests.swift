import Testing
import Foundation
import Mockable
@testable import Mangos2d

@MainActor
@Suite(.mockingSDL)
struct BMFontCacheTests {
    @Test
    func sharedInstanceIsSingleton() throws {
        let cache1 = BMFontCache.shared
        let cache2 = BMFontCache.shared
        #expect(cache1 === cache2)
    }

    @MainActor
    struct AddFontAtPathTests {
        init() {
            Director.shared.displayScale = 1
            BMFontCache.shared.removeAllFonts()
            stubExistingImages()
        }

        @Test
        func loadsNewFont() throws {
            let fontData = createSampleBMFontData()
            given(mockSDL).loadFile(at: .value("test.fnt")).willReturn(fontData)

            let font = try BMFontCache.shared.addFont(atPath: "test.fnt")

            verify(mockSDL).loadFile(at: .value("test.fnt")).called(1)
            #expect(font.info.face == "TestFont")
            #expect(font.info.size == 24)
            #expect(font.chars.count == 1)
        }

        @Test
        func returnsCachedFont() throws {
            let fontData = createSampleBMFontData()
            given(mockSDL).loadFile(at: .value("cached.fnt")).willReturn(fontData)

            let font1 = try BMFontCache.shared.addFont(atPath: "cached.fnt")
            let font2 = try BMFontCache.shared.addFont(atPath: "cached.fnt")

            verify(mockSDL).loadFile(at: .value("cached.fnt")).called(1)
            #expect(font1.info.face == font2.info.face)
            #expect(font1.info.size == font2.info.size)
        }

        @Test
        func differentPathsLoadsMultipleFonts() throws {
            let fontData1 = createSampleBMFontData(face: "Font One")
            let fontData2 = createSampleBMFontData(face: "Font Two")
            given(mockSDL).loadFile(at: .value("font1.fnt")).willReturn(fontData1)
            given(mockSDL).loadFile(at: .value("font2.fnt")).willReturn(fontData2)

            let font1 = try BMFontCache.shared.addFont(atPath: "font1.fnt")
            let font2 = try BMFontCache.shared.addFont(atPath: "font2.fnt")

            verify(mockSDL).loadFile(at: .value("font1.fnt")).called(1)
            verify(mockSDL).loadFile(at: .value("font2.fnt")).called(1)
            #expect(font1.info.face == "Font One")
            #expect(font2.info.face == "Font Two")
        }
    }

    @MainActor
    struct InvalidFontTests {
        init() {
            Director.shared.displayScale = 1
            BMFontCache.shared.removeAllFonts()
        }

        @Test
        func throwsWhenFontIsMissing() {
            given(mockSDL).loadFile(at: .any).willThrow(SDLError(message: "No such file"))

            let error = #expect(throws: AssetError.self) { try BMFontCache.shared.addFont(atPath: "Fonts/a.fnt") }
            #expect(error?.description == "Fonts/a.fnt: SDL failed: No such file")
            #expect(throws: AssetError.self) { try LabelNode(bmFontAtPath: "Fonts/a.fnt") }
        }

        @Test
        func throwsWhenImageIsMissing() {
            given(mockSDL).loadFile(at: .any).willReturn(createSampleBMFontData())
            given(mockSDL).getPathInfo(at: .any).willReturn(nil)

            let error = #expect(throws: AssetError.self) { try BMFontCache.shared.addFont(atPath: "Fonts/a.fnt") }
            #expect(error?.description == "Fonts/a.fnt: the image Fonts/test.png doesn't exist")
            #expect(BMFontCache.shared.font(forKey: "Fonts/a.fnt") == nil)
        }
    }

    @MainActor
    struct AddFontForKeyTests {
        init() {
            BMFontCache.shared.removeAllFonts()
        }

        @Test
        func addsFontToCache() throws {
            let font = createSampleBMFont()
            
            BMFontCache.shared.addFont(font, forKey: "test_key")
            
            let retrievedFont = BMFontCache.shared.font(forKey: "test_key")
            #expect(retrievedFont != nil)
            #expect(retrievedFont?.info.face == "Test Font")
            #expect(retrievedFont?.info.size == 32)
        }

        @Test
        func replacesExistingFont() throws {
            let font1 = createSampleBMFont(face: "Original Font")
            let font2 = createSampleBMFont(face: "Replacement Font")

            BMFontCache.shared.addFont(font1, forKey: "replaceable")
            #expect(BMFontCache.shared.font(forKey: "replaceable")?.info.face == "Original Font")

            BMFontCache.shared.addFont(font2, forKey: "replaceable")
            #expect(BMFontCache.shared.font(forKey: "replaceable")?.info.face == "Replacement Font")
        }
    }

    @MainActor
    struct FontForKeyTests {
        init() {
            BMFontCache.shared.removeAllFonts()
        }

        @Test
        func returnsNilForNonexistentFont() throws {
            let font = BMFontCache.shared.font(forKey: "nonexistent.fnt")
            #expect(font == nil)
        }

        @Test
        func returnsCachedFont() throws {
            let font = createSampleBMFont()
            BMFontCache.shared.addFont(font, forKey: "cached_font")

            let retrievedFont = BMFontCache.shared.font(forKey: "cached_font")
            
            #expect(retrievedFont != nil)
            #expect(retrievedFont?.info.face == font.info.face)
            #expect(retrievedFont?.info.size == font.info.size)
        }
    }

    @MainActor
    struct RemoveFontTests {
        init() {
            BMFontCache.shared.removeAllFonts()
        }

        @Test
        func removesSpecificFont() throws {
            let font1 = createSampleBMFont(face: "Font One")
            let font2 = createSampleBMFont(face: "Font Two")
            
            BMFontCache.shared.addFont(font1, forKey: "font1")
            BMFontCache.shared.addFont(font2, forKey: "font2")

            #expect(BMFontCache.shared.font(forKey: "font1") != nil)
            #expect(BMFontCache.shared.font(forKey: "font2") != nil)

            let removedFont = BMFontCache.shared.removeFont(forKey: "font1")

            #expect(removedFont != nil)
            #expect(removedFont?.info.face == "Font One")
            #expect(BMFontCache.shared.font(forKey: "font1") == nil)
            #expect(BMFontCache.shared.font(forKey: "font2") != nil)
        }

        @Test
        func returnsNilForNonexistentKey() throws {
            let removedFont = BMFontCache.shared.removeFont(forKey: "nonexistent")
            #expect(removedFont == nil)
        }
    }

    @MainActor
    struct RemoveAllFontsTests {
        init() {
            Director.shared.displayScale = 1
            BMFontCache.shared.removeAllFonts()
            stubExistingImages()
        }

        @Test
        func clearsEntireCache() throws {
            let font1 = createSampleBMFont(face: "Font One")
            let font2 = createSampleBMFont(face: "Font Two")
            
            BMFontCache.shared.addFont(font1, forKey: "font1")
            BMFontCache.shared.addFont(font2, forKey: "font2")

            #expect(BMFontCache.shared.font(forKey: "font1") != nil)
            #expect(BMFontCache.shared.font(forKey: "font2") != nil)

            BMFontCache.shared.removeAllFonts()

            #expect(BMFontCache.shared.font(forKey: "font1") == nil)
            #expect(BMFontCache.shared.font(forKey: "font2") == nil)
        }

        @Test
        func allowsReloading() throws {
            let fontData = createSampleBMFontData()
            given(mockSDL).loadFile(at: .value("reload_test.fnt")).willReturn(fontData)

            // Add font
            _ = try BMFontCache.shared.addFont(atPath: "reload_test.fnt")

            // Clear cache
            BMFontCache.shared.removeAllFonts()

            // Should be able to load again
            let newFont = try BMFontCache.shared.addFont(atPath: "reload_test.fnt")

            verify(mockSDL).loadFile(at: .value("reload_test.fnt")).called(2)
            #expect(newFont.info.face == "TestFont")
        }
    }
}

// MARK: - Test Helpers

private func createSampleBMFont(face: String = "Test Font", size: UInt16 = 32) -> BMFont {
    let info = BMFont.Info(
        face: face,
        size: size,
        bold: false,
        italic: false,
        charset: nil,
        unicode: true,
        stretchH: 100,
        smooth: true,
        aa: 1,
        padding: BMFont.Info.Padding(top: 0, right: 0, bottom: 0, left: 0),
        spacing: BMFont.Info.Spacing(horizontal: 0, vertical: 0),
        outline: nil
    )
    
    let common = BMFont.Common(
        lineHeight: 40,
        base: 32,
        scaleW: 256,
        scaleH: 256,
        pages: 1,
        packed: false,
        alphaChnl: nil,
        redChnl: nil,
        greenChnl: nil,
        blueChnl: nil
    )

    let char65 = Unicode.Scalar(0x0065)! // 'A'
    let char66 = Unicode.Scalar(0x0066)! // 'B'

    let char = BMFont.Char(
        id: char65,
        x: 0,
        y: 0,
        width: 32,
        height: 32,
        xoffset: 0,
        yoffset: 0,
        xadvance: 32,
        page: 0,
        chnl: [],
        letter: "A"
    )
    
    let kerning = BMFont.Kerning(
        first: char65,
        second: char66,
        amount: -2
    )
    
    return BMFont(
        info: info,
        common: common,
        pagePaths: ["test.png"],
        chars: [char65: char],
        invalidChar: nil,
        kernings: [BMFont.KerningPair(first: char65, second: char66): kerning],
        contentScaleFactor: 1
    )
}

private func createSampleBMFontData(face: String = "TestFont") -> Data {
    let bmFontText = """
        info face="\(face)" size=24 bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=0,0
        common lineHeight=30 base=24 scaleW=128 scaleH=128 pages=1 packed=0
        page id=0 file="test.png"
        chars count=1
        char id=65 x=0 y=0 width=24 height=24 xoffset=0 yoffset=0 xadvance=24 page=0 chnl=0 letter="A"
        kernings count=0
        """
    return bmFontText.data(using: .utf8)!
}
