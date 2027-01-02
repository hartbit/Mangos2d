import Foundation
import SDL
import Testing
@testable import Mangos2d

@Suite(.usingRealSDL)
struct ImageLoadingTests {
    @Test(arguments: ["png", "PNG"])
    func keepsTheColorsOfTransparentPixels(fileExtension: String) throws {
        // Opaque, partly transparent and fully transparent pixels, as red, green, blue and alpha.
        let pixels: [UInt8] = [
            200, 100, 50, 255,
            10, 20, 30, 40,
            255, 240, 230, 0,
        ]
        let path = FileManager.default.temporaryDirectory.appending(path: "\(UUID()).\(fileExtension)").path()
        defer { try? FileManager.default.removeItem(atPath: path) }
        var source = pixels
        try source.withUnsafeMutableBytes { bytes in
            let surface = try sdlCall(SDL_CreateSurfaceFrom(3, 1, SDL_PIXELFORMAT_RGBA32, bytes.baseAddress, 12))
            defer { SDL_DestroySurface(surface) }
            try sdlCall(SDL_SavePNG(surface, path))
        }

        let loaded = try sdl.loadImage(at: path)
        defer { SDL_DestroySurface(loaded) }
        let surface = try sdlCall(SDL_ConvertSurface(loaded, SDL_PIXELFORMAT_RGBA32))
        defer { SDL_DestroySurface(surface) }

        #expect(Array(UnsafeRawBufferPointer(start: surface.pointee.pixels, count: 12)) == pixels)
    }

    @Test
    func throwsWhenThePNGFileIsMissing() {
        #expect(throws: SDLError.self) { try sdl.loadImage(at: "missing.png") }
    }
}
