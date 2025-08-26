import SDL
import SDLTTF

/// A drawable node that displays text using TTF fonts.
///
/// `LabelNode` renders text with customizable properties like color, alignment, and wrapping.
///
/// ## Usage
///
/// ```swift
/// let font = TTFFontCache.shared.addFont(atPath: "font.ttf")
/// let label = LabelNode(ttfFont: font)
/// label.text = "Hello, World!"
/// label.color = .white
/// label.anchorPoint = Point(x: 0.5, y: 0.5) // Center anchor
/// 
/// // For wrapped text
/// label.wrapWidth = 200
/// label.horizontalAlignment = .center
/// ```
public class LabelNode: Node, @MainActor DrawableNode {
    /// Horizontal text alignment options for wrapped text.
    public enum HorizontalAlignment {
        /// Align text to the left edge.
        case left
        /// Center text horizontally.
        case center
        /// Align text to the right edge.
        case right

        internal var ttfAlignment: TTF_HorizontalAlignment {
            switch self {
            case .left:
                return TTF_HORIZONTAL_ALIGN_LEFT
            case .center:
                return TTF_HORIZONTAL_ALIGN_CENTER
            case .right:
                return TTF_HORIZONTAL_ALIGN_RIGHT
            }
        }
    }

    private enum Font {
        case ttf(TTFFont)
    }

    private var renderComponent: TextureRenderComponent?
    private var font: Font
    private var isTextureDirty: Bool = true
    private var cachedSize: Size = .zero
    private var isSizeDirty: Bool = true

    public var anchorPoint: Point = Point(x: 0.5, y: 0.5) {
        didSet {
            if anchorPoint != oldValue {
                renderComponent?.setGeometryDirty()
            }
        }
    }

    /// The color of the text. Defaults to black.
    public var color: Color = .black {
        didSet {
            if color != oldValue {
                isTextureDirty = true
            }
        }
    }

    /// The text to display. Defaults to empty string.
    public var text: String = "" {
        didSet {
            if text != oldValue {
                isTextureDirty = true
                isSizeDirty = true
            }
        }
    }

    /// The maximum width for text wrapping in points. When nil, text does not wrap.
    public var wrapWidth: Int? = nil {
        didSet {
            if wrapWidth != oldValue {
                isTextureDirty = true
                isSizeDirty = true
            }
        }
    }

    /// The horizontal alignment for wrapped text. Only affects text when `wrapWidth` is set.
    /// Defaults to `.left`.
    public var horizontalAlignment: HorizontalAlignment = .left {
        didSet {
            if case .ttf = font, horizontalAlignment != oldValue {
                isTextureDirty = true
            }
        }
    }

    public var texture: Texture? {
        return renderComponent?.texture
    }

    public var size: Size {
        if isSizeDirty {
            cachedSize = calculateTextSize()
            isSizeDirty = false
        }
        return cachedSize
    }

    // TODO: Support letter spacing once v3.4 of SDL_TTF is out.
    // public var letterSpacing: Double {
    //     didSet {
    //         if case .ttf = font, letterSpacing != oldValue {
    //             isTextureDirty = true
    //         }
    //     }
    // }

    /// The spacing between lines in pixels.
    public var lineSpacing: Int {
        didSet {
            if case .ttf = font, lineSpacing != oldValue {
                isTextureDirty = true
                isSizeDirty = true
            }
        }
    }

    /// The TTF font used to render the text.
    public var ttfFont: TTFFont? {
        get {
            switch font {
            case .ttf(let ttfFont):
                return ttfFont
            }
        }
        set {
            if let newValue {
                font = .ttf(newValue)
                isTextureDirty = true
                isSizeDirty = true
            }
        }
    }

    /// Creates a label node with the specified TTF font.
    /// - Parameter ttfFont: The TTF font to use for text rendering.
    public init(ttfFont: TTFFont) {
        font = .ttf(ttfFont)
        renderComponent = nil
        // TODO: Support letter spacing once v3.4 of SDL_TTF is out.
        // letterSpacing = try! sdlCall(TTF_GetFontCharSpacing(ttfFont.sdlFont))
        lineSpacing = sdl.getFontLineSkip(ttfFont.sdlFont)
    }

    /// Creates a label node by loading a TTF font from the specified path.
    /// - Parameter path: The path to the TTF font file.
    /// - Note: The font is loaded through the `TTFFontCache`.
    public convenience init(ttfFontAtPath path: String) {
        self.init(ttfFont: TTFFontCache.shared.addFont(atPath: path))
    }

    public func render<R: Renderer>(with renderer: R) {
        if renderComponent == nil || isTextureDirty {
            let newTexture = renderTexture(with: renderer)
            if renderComponent == nil {
                renderComponent = TextureRenderComponent(texture: newTexture)
            } else {
                renderComponent!.texture = newTexture
            }
            isTextureDirty = false
        }

        renderComponent?.render(
            with: renderer,
            color: color,
            inheritedAlpha: inheritedAlpha,
            anchorPoint: anchorPoint,
            worldTransform: worldTransform
        )
    }

    internal func renderTexture<R: Renderer>(with renderer: R) -> Texture {
        switch font {
        case .ttf(let ttfFont):
            sdl.setFontLineSkip(ttfFont.sdlFont, lineSpacing)
            sdl.setFontWrapAlignment(ttfFont.sdlFont, horizontalAlignment.ttfAlignment)
            let surface = sdl.renderFont(ttfFont.sdlFont, text: text, color: color, wrapWidth: wrapWidth)
            return Texture(surface: surface)
        }
    }

    internal override func setWorldTransformDirty() {
        super.setWorldTransformDirty()
        renderComponent?.setGeometryDirty()
    }
    
    private func calculateTextSize() -> Size {
        switch font {
        case .ttf(let ttfFont):
            return sdl.getFontStringSize(ttfFont.sdlFont, text: text, wrapWidth: wrapWidth)
        }
    }
}
