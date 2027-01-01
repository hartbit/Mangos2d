import Testing
import SDL
import SDLTTF
@testable import Mangos2d

/// Renders text with values that SDL_ttf refuses, or can't handle.
@Suite(.usingRealSDL)
@MainActor
struct TextRenderingTests {
    private let font: TTFFont

    init() {
        _ = TTF_Init()
        font = TTFFont.fpsFont(size: 32)
    }

    @Test(arguments: [Int.min, -1, Int(Int32.max), Int.max])
    func wrapsOnlyAtNewlinesWhenWidthIsOutOfRange(wrapWidth: Int) throws {
        let text = "60 FPS\n60 FPS"
        let expected = sdl.getFontStringSize(font.sdlFont, text: text, wrapWidth: 0)

        let size = sdl.getFontStringSize(font.sdlFont, text: text, wrapWidth: wrapWidth)
        let surface = try sdl.renderFont(font.sdlFont, text: text, color: .white, wrapWidth: wrapWidth)
        defer { SDL_DestroySurface(surface) }

        #expect(size == expected)
        #expect(Double(surface.pointee.w) == expected.width)
    }

    @Test(arguments: ["", "\u{200B}", "\u{FEFF}"])
    func measuresWrappedTextWithoutVisibleCharacters(text: String) {
        let size = sdl.getFontStringSize(font.sdlFont, text: text, wrapWidth: 100)

        #expect(size == sdl.getFontStringSize(font.sdlFont, text: text, wrapWidth: nil))
    }

    @Test(arguments: [Int.min, Int.max])
    func acceptsHugeLineSpacing(lineSpacing: Int) {
        sdl.setFontLineSkip(font.sdlFont, lineSpacing)

        let size = sdl.getFontStringSize(font.sdlFont, text: "60 FPS\n60 FPS", wrapWidth: 0)

        #expect(size.width > 0)
    }

    @Test
    func labelsWithHugeLineSpacingCanBeRendered() {
        let renderer = MockRenderer()
        let label = LabelNode(ttfFont: font)
        label.text = "60 FPS\n60 FPS"
        label.wrapWidth = .max
        label.lineSpacing = .min

        // Nothing fits in the texture, so it isn't drawn.
        let texture = label.renderComponents[0].texture
        #expect(texture?.sdlTexture(with: renderer) == nil)
    }
}

/// Uploads textures with SDL's software renderer.
@Suite(.usingRealSDL)
@MainActor
struct TextureUploadTests {
    @Test
    func returnsNoTextureWhenUploadFails() throws {
        let target = try #require(SDL_CreateSurface(8, 8, SDL_PIXELFORMAT_RGBA32))
        defer { SDL_DestroySurface(target) }
        let renderer = SDLRenderer(try #require(SDL_CreateSoftwareRenderer(target)))
        // An empty surface can't become a texture.
        let surface = try #require(SDL_CreateSurface(0, 0, SDL_PIXELFORMAT_RGBA32))
        defer { SDL_DestroySurface(surface) }

        #expect(renderer.createTexture(from: surface) == nil)
    }
}
