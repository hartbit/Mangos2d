import Foundation
import SDL
import SDLImage
import SDLTTF
import Mockable

@Mockable
internal protocol SDL {
    func loadFile(at path: String) -> Data
    func loadImage(at path: String) -> UnsafeMutablePointer<SDL_Surface>
    func destroySurface(_ surface: UnsafeMutablePointer<SDL_Surface>)
    func destroyTexture(_ texture: UnsafeMutablePointer<SDL_Texture>)

    // Fonts
    func openFont(at path: String) -> OpaquePointer
    func copyFont(_ font: OpaquePointer) -> OpaquePointer
    func getFontFamilyName(_ font: OpaquePointer) -> String
    func getFontSize(_ font: OpaquePointer) -> Float
    func setFontSize(_ font: OpaquePointer, _ size: Float)
    func getFontStyle(_ font: OpaquePointer) -> TTF_FontStyleFlags
    func setFontStyle(_ font: OpaquePointer, _ size: TTF_FontStyleFlags)
    func getFontLineSkip(_ font: OpaquePointer) -> Int
    func setFontLineSkip(_ font: OpaquePointer, _ lineSkip: Int)
    func setFontWrapAlignment(_ font: OpaquePointer, _ alignment: TTF_HorizontalAlignment)
    func getFontStringSize(_ font: OpaquePointer, text: String, wrapWidth: Int?) -> Size
    func renderFont(_ font: OpaquePointer, text: String, color: Color, wrapWidth: Int?) -> UnsafeMutablePointer<SDL_Surface>
    func closeFont(_ font: OpaquePointer)
}

internal class RealSDL: SDL {
    func loadFile(at path: String) -> Data {
        var dataSize: size_t = 0
        let dataPtr = try! sdlCall(SDL_LoadFile(path, &dataSize))
        return Data(bytesNoCopy: dataPtr, count: dataSize, deallocator: .custom { pointer, _ in
            SDL_free(pointer)
        })
    }

    func loadImage(at path: String) -> UnsafeMutablePointer<SDL_Surface> {
        return try! sdlCall(IMG_Load(path))
    }

    func destroySurface(_ surface: UnsafeMutablePointer<SDL_Surface>) {
        SDL_DestroySurface(surface)
    }

    func destroyTexture(_ texture: UnsafeMutablePointer<SDL_Texture>) {
        SDL_DestroyTexture(texture)
    }

    func openFont(at path: String) -> OpaquePointer {
        return try! sdlCall(TTF_OpenFont(path, 17))
    }

    func copyFont(_ font: OpaquePointer) -> OpaquePointer {
        return try! sdlCall(TTF_CopyFont(font))
    }

    func getFontFamilyName(_ font: OpaquePointer) -> String {
        return String(cString: try! sdlCall(TTF_GetFontFamilyName(font)))
    }

    func getFontSize(_ font: OpaquePointer) -> Float {
        return try! sdlCall(TTF_GetFontSize(font))
    }

    func setFontSize(_ font: OpaquePointer, _ size: Float) {
        try! sdlCall(TTF_SetFontSize(font, size))
    }

    func getFontStyle(_ font: OpaquePointer) -> TTF_FontStyleFlags {
        try! sdlCall(TTF_GetFontStyle(font))
    }

    func setFontStyle(_ font: OpaquePointer, _ style: TTF_FontStyleFlags) {
        try! sdlCall(TTF_SetFontStyle(font, style))
    }

    func getFontLineSkip(_ font: OpaquePointer) -> Int {
        return Int(try! sdlCall(TTF_GetFontLineSkip(font)))
    }

    func setFontLineSkip(_ font: OpaquePointer, _ lineSkip: Int) {
        try! sdlCall(TTF_SetFontLineSkip(font, Int32(lineSkip)))
    }

    func setFontWrapAlignment(_ font: OpaquePointer, _ alignment: TTF_HorizontalAlignment) {
        try! sdlCall(TTF_SetFontWrapAlignment(font, alignment))
    }

    func getFontStringSize(_ font: OpaquePointer, text: String, wrapWidth: Int?) -> Size {
        var width: Int32 = 0
        var height: Int32 = 0
        if let wrapWidth {
            try! sdlCall(TTF_GetStringSizeWrapped(font, text, 0, Int32(wrapWidth), &width, &height))
        } else {
            try! sdlCall(TTF_GetStringSize(font, text, 0, &width, &height))
        }
        return Size(width: Double(width), height: Double(height))
    }

    func renderFont(_ font: OpaquePointer, text: String, color: Color, wrapWidth: Int?) -> UnsafeMutablePointer<SDL_Surface> {
        if let wrapWidth {
            return try! sdlCall(TTF_RenderText_Blended_Wrapped(font, text, 0, color.sdlColor, Int32(wrapWidth)))
        } else {
            return try! sdlCall(TTF_RenderText_Blended(font, text, 0, color.sdlColor))
        }
    }

    func closeFont(_ font: OpaquePointer) {
        TTF_CloseFont(font)
    }
}

#if MOCKING
nonisolated(unsafe) internal let realSDL = RealSDL()
nonisolated(unsafe) internal let mockSDL = MockSDL()
nonisolated(unsafe) internal var sdl: SDL = realSDL
#else
nonisolated(unsafe) internal let sdl = RealSDL()
#endif
