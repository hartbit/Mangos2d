import Testing
import SDL
import SDLTTF
@testable import Mangos2d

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
