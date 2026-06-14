import Foundation
import SDLTTF

/// A minimal subset of Roboto Regular containing only the glyphs the FPS counter draws:
/// the digits, a space, `.`, and the letters `F`, `P`, and `S`. Roboto is licensed under
/// the Apache License 2.0. Regenerate with:
///
///     pyftsubset Roboto-Regular.ttf --text=" 0123456789.FPS" \
///         --no-hinting --desubroutinize --layout-features='' \
///         --drop-tables+=GSUB,GPOS,GDEF --output-file=RobotoFPS-subset.ttf
fileprivate let fpsFontBase64 = """
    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
    """

/// Backing storage for the decoded FPS font bytes. `SDL_IOFromConstMem` does not copy the
/// buffer, and SDL_ttf reads glyph data from it lazily, so the bytes must outlive every font
/// opened from them. The buffer is allocated once and kept for the process lifetime.
nonisolated(unsafe) fileprivate let fpsFontBytes: UnsafeRawBufferPointer = {
    let data = Data(base64Encoded: fpsFontBase64, options: .ignoreUnknownCharacters)!
    let buffer = UnsafeMutableRawBufferPointer.allocate(byteCount: data.count, alignment: 1)
    data.copyBytes(to: buffer)
    return UnsafeRawBufferPointer(buffer)
}()

/// Fonts compiled directly into the Mangos2d binary.
///
/// Engine-owned UI — currently just the debug FPS overlay — needs to render text without
/// relying on a font being present in the host app's bundle or on the platform's system
/// fonts (there is no portable way to locate a system font, and iOS exposes none usable by
/// SDL_ttf). The bytes are decoded from a base64 literal at runtime and handed to SDL_ttf
/// through an in-memory stream, so no asset file is shipped and the same code path works on
/// every platform.
extension TTFFont {
    /// Opens the embedded FPS overlay font at the given point size.
    /// - Parameter size: The font's point size, in pixels.
    static func fpsFont(size: Float) -> TTFFont {
        let sdlFont = sdl.openFont(fromConstMemory: fpsFontBytes.baseAddress!, length: fpsFontBytes.count, size: size)
        return TTFFont(sdlFont: sdlFont, originalFont: nil)
    }
}
