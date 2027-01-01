import Testing
import SDL
import SDLTTF
@testable import Mangos2d

/// Verifies the font compiled into the engine binary (used by the debug FPS overlay) is a
/// valid, loadable TTF that covers every glyph the counter draws. Runs against real SDL_ttf,
/// so it guards against the embedded base64 blob being corrupted or regenerated incorrectly.
@Suite(.usingRealSDL)
@MainActor
struct EmbeddedFontTests {
    init() {
        // TTF_Init is reference-counted and idempotent; required before opening any font.
        _ = TTF_Init()
    }

    @Test
    func loadsAndMeasuresText() {
        let font = TTFFont.fpsFont(size: 32)
        let size = sdl.getFontStringSize(font.sdlFont, text: "60 FPS", wrapWidth: nil)
        #expect(size.width > 0)
        #expect(size.height > 0)
    }

    @Test
    func rendersEveryGlyphItCovers() throws {
        let font = TTFFont.fpsFont(size: 32)
        // Every character the "%.0f FPS" format can produce.
        let surface = try sdl.renderFont(font.sdlFont, text: "0123456789. FPS", color: .white, wrapWidth: nil)
        defer { SDL_DestroySurface(surface) }
        #expect(surface.pointee.w > 0)
        #expect(surface.pointee.h > 0)
    }
}
