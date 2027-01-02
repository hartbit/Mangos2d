import Foundation
import SDL
import SDLImage
import SDLTTF
import Mockable

@Mockable
internal protocol SDL {
    func getPathInfo(at path: String) -> SDL_PathInfo?
    func loadFile(at path: String) throws -> Data
    func loadImage(at path: String) throws -> UnsafeMutablePointer<SDL_Surface>
    func destroySurface(_ surface: UnsafeMutablePointer<SDL_Surface>)
    func destroyTexture(_ texture: UnsafeMutablePointer<SDL_Texture>)

    // Fonts
    func openFont(at path: String) throws -> OpaquePointer
    func openFont(fromConstMemory memory: UnsafeRawPointer, length: Int, size: Float) -> OpaquePointer
    func copyFont(_ font: OpaquePointer) -> OpaquePointer
    func getFontFamilyName(_ font: OpaquePointer) -> String?
    func getFontSize(_ font: OpaquePointer) -> Float
    func setFontSize(_ font: OpaquePointer, _ size: Float) throws
    func getFontStyle(_ font: OpaquePointer) -> TTF_FontStyleFlags
    func setFontStyle(_ font: OpaquePointer, _ size: TTF_FontStyleFlags)
    func getFontLineSkip(_ font: OpaquePointer) -> Int
    func setFontLineSkip(_ font: OpaquePointer, _ lineSkip: Int)
    func setFontWrapAlignment(_ font: OpaquePointer, _ alignment: TTF_HorizontalAlignment)
    func getFontStringSize(_ font: OpaquePointer, text: String, wrapWidth: Int?) -> Size
    func renderFont(_ font: OpaquePointer, text: String, color: Color, wrapWidth: Int?) throws -> UnsafeMutablePointer<SDL_Surface>
    func closeFont(_ font: OpaquePointer)

    // Window
    func getWindowSizeInPixels(_ window: OpaquePointer?) throws -> Size
    func getWindowDisplayScale(_ window: OpaquePointer?) throws -> Double
    func getWindowSafeArea(_ window: OpaquePointer?) throws -> Rect

    // Filesystem
    func getPrefPath(org: String, app: String) throws -> String
    func saveFile(data: Data, at path: String) throws
    func createDirectory(at path: String) throws
    func renamePath(_ path: String, to newPath: String) throws

    // Locale
    func getPreferredLocales() -> [(language: String, country: String?)]
}

internal class RealSDL: SDL {
    func getPathInfo(at path: String) -> SDL_PathInfo? {
        var pathInfo = SDL_PathInfo()
        let success = SDL_GetPathInfo(path, &pathInfo)
        return success ? pathInfo : nil
    }

    func loadFile(at path: String) throws -> Data {
        var dataSize: size_t = 0
        let dataPtr = try sdlCall(SDL_LoadFile(path, &dataSize))
        return Data(bytesNoCopy: dataPtr, count: dataSize, deallocator: .custom { pointer, _ in
            SDL_free(pointer)
        })
    }

    func loadImage(at path: String) throws -> UnsafeMutablePointer<SDL_Surface> {
        // On Apple platforms, `IMG_Load` decodes PNG files with ImageIO, which multiplies colors by their alpha.
        // SDL_image reverses it, but the colors of partly transparent pixels are rounded, and those of fully
        // transparent pixels become black. `SDL_LoadPNG` keeps them, and decodes the same way on all platforms.
        // SDL only recommends it for trusted files, such as those that ship with the game.
        if path.lowercased().hasSuffix(".png") {
            return try sdlCall(SDL_LoadPNG(path))
        } else {
            return try sdlCall(IMG_Load(path))
        }
    }

    func destroySurface(_ surface: UnsafeMutablePointer<SDL_Surface>) {
        SDL_DestroySurface(surface)
    }

    func destroyTexture(_ texture: UnsafeMutablePointer<SDL_Texture>) {
        SDL_DestroyTexture(texture)
    }

    func openFont(at path: String) throws -> OpaquePointer {
        return try sdlCall(TTF_OpenFont(path, 17))
    }

    func openFont(fromConstMemory memory: UnsafeRawPointer, length: Int, size: Float) -> OpaquePointer {
        // `closeio: true` closes the IOStream when the font is closed. The backing memory is
        // owned by the caller and must remain valid for the font's lifetime (see EmbeddedFont).
        let stream = try! sdlCall(SDL_IOFromConstMem(memory, length))
        return try! sdlCall(TTF_OpenFontIO(stream, true, size))
    }

    func copyFont(_ font: OpaquePointer) -> OpaquePointer {
        return try! sdlCall(TTF_CopyFont(font))
    }

    func getFontFamilyName(_ font: OpaquePointer) -> String? {
        return TTF_GetFontFamilyName(font).map { String(cString: $0) }
    }

    func getFontSize(_ font: OpaquePointer) -> Float {
        return try! sdlCall(TTF_GetFontSize(font))
    }

    func setFontSize(_ font: OpaquePointer, _ size: Float) throws {
        try sdlCall(TTF_SetFontSize(font, size))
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
        // SDL_ttf multiplies the value by the number of lines, so clamp it well before that overflows.
        try! sdlCall(TTF_SetFontLineSkip(font, Int32(Int16(clamping: lineSkip))))
    }

    func setFontWrapAlignment(_ font: OpaquePointer, _ alignment: TTF_HorizontalAlignment) {
        try! sdlCall(TTF_SetFontWrapAlignment(font, alignment))
    }

    func getFontStringSize(_ font: OpaquePointer, text: String, wrapWidth: Int?) -> Size {
        var width: Int32 = 0
        var height: Int32 = 0
        // SDL_ttf refuses to wrap text without any visible character, such as a zero-width space.
        if wrapWidth.map({ TTF_GetStringSizeWrapped(font, text, 0, ttfWrapWidth($0), &width, &height) }) != true {
            try! sdlCall(TTF_GetStringSize(font, text, 0, &width, &height))
        }
        return Size(width: Double(width), height: Double(height))
    }

    func renderFont(_ font: OpaquePointer, text: String, color: Color, wrapWidth: Int?) throws -> UnsafeMutablePointer<SDL_Surface> {
        if let wrapWidth {
            return try sdlCall(TTF_RenderText_Blended_Wrapped(font, text, 0, color.sdlColor, ttfWrapWidth(wrapWidth)))
        } else {
            return try sdlCall(TTF_RenderText_Blended(font, text, 0, color.sdlColor))
        }
    }

    /// Converts a wrap width to one that SDL_ttf accepts, where 0 only breaks lines at newlines.
    ///
    /// SDL_ttf renders wrapped text in a surface as wide as the wrap width, so a width larger than any texture
    /// can be (such as `Int.max`) also only breaks lines at newlines.
    private func ttfWrapWidth(_ wrapWidth: Int) -> Int32 {
        return (0...16384).contains(wrapWidth) ? Int32(wrapWidth) : 0
    }

    func closeFont(_ font: OpaquePointer) {
        TTF_CloseFont(font)
    }

    func getWindowSizeInPixels(_ window: OpaquePointer?) throws -> Size {
        var width: Int32 = 0
        var height: Int32 = 0
        try sdlCall(SDL_GetWindowSizeInPixels(window, &width, &height))
        return Size(width: Double(width), height: Double(height))
    }

    func getWindowDisplayScale(_ window: OpaquePointer?) throws -> Double {
        let scale = SDL_GetWindowDisplayScale(window)
        guard scale > 0 else { try throwSDLError() }
        return Double(scale)
    }

    func getWindowSafeArea(_ window: OpaquePointer?) throws -> Rect {
        var rect = SDL_Rect()
        try sdlCall(SDL_GetWindowSafeArea(window, &rect))
        return Rect(
            x: Double(rect.x),
            y: Double(rect.y),
            width: Double(rect.w),
            height: Double(rect.h)
        )
    }

    func getPrefPath(org: String, app: String) throws -> String {
        let cPath = try sdlCall(SDL_GetPrefPath(org, app))
        defer { SDL_free(cPath) }
        return String(cString: cPath)
    }

    func saveFile(data: Data, at path: String) throws {
        try data.withUnsafeBytes { bytes in
            guard let baseAddress = bytes.baseAddress else {
                throw SDLError(message: "Data buffer is empty")
            }
            try sdlCall(SDL_SaveFile(path, baseAddress, bytes.count))
        }
    }

    func createDirectory(at path: String) throws {
        try sdlCall(SDL_CreateDirectory(path))
    }

    func renamePath(_ path: String, to newPath: String) throws {
        try sdlCall(SDL_RenamePath(path, newPath))
    }

    func getPreferredLocales() -> [(language: String, country: String?)] {
        var count: Int32 = 0
        guard let locales = SDL_GetPreferredLocales(&count) else {
            return []
        }
        defer { SDL_free(locales) }

        var result: [(language: String, country: String?)] = []
        for i in 0..<Int(count) {
            guard let locale = locales[i] else { continue }
            let language = String(cString: locale.pointee.language)
            let country: String? = locale.pointee.country.map { String(cString: $0) }
            result.append((language: language, country: country))
        }
        return result
    }
}

#if MOCKING
nonisolated(unsafe) internal let realSDL = RealSDL()
nonisolated(unsafe) internal let mockSDL = MockSDL()
nonisolated(unsafe) internal var sdl: SDL = realSDL
#else
nonisolated(unsafe) internal let sdl = RealSDL()
#endif
