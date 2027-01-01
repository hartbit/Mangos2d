import SDLTTF

/// A TTF font that can be used to render `LabelNode`s.
public class TTFFont {
    public struct Style: OptionSet, Sendable {
        public let rawValue: UInt32

        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        public static let bold = Style(rawValue: 1 << 0)
        public static let italic = Style(rawValue: 1 << 1)
        public static let underlined = Style(rawValue: 1 << 2)
        public static let strikethrough = Style(rawValue: 1 << 3)
    }

    internal let sdlFont: OpaquePointer
    private let originalFont: TTFFont?

    /// The name of the font's family, or nil if the font file doesn't have one.
    public var familyName: String? {
        return sdl.getFontFamilyName(sdlFont)
    }

    /// The size of the font in points. Must be greater than 0.
    public var size: Float {
        get {
            return sdl.getFontSize(sdlFont)
        }
        set {
            guard newValue > 0 && newValue.isFinite else {
                fatalError("The font size must be finite and greater than 0, but was \(newValue)")
            }
            do {
                try sdl.setFontSize(sdlFont, newValue)
            } catch {
                fatalError("Can't set the font size to \(newValue): \(error)")
            }
        }
    }

    public var style: Style {
        get {
            return Style(rawValue: sdl.getFontStyle(sdlFont))
        }
        set {
            sdl.setFontStyle(sdlFont, newValue.rawValue)
        }
    }

    internal init(sdlFont: OpaquePointer, originalFont: TTFFont?) {
        self.sdlFont = sdlFont
        self.originalFont = originalFont
    }

    deinit {
        sdl.closeFont(sdlFont)
    }

    public func withSize(_ size: Float) -> TTFFont {
        let newFont = copy()
        newFont.size = size
        return newFont
    }

    public func withStyle(_ style: Style) -> TTFFont {
        let newFont = copy()
        newFont.style = style
        return newFont
    }

    internal func copy() -> TTFFont {
        return TTFFont(sdlFont: sdl.copyFont(sdlFont), originalFont: originalFont ?? self)
    }
}

