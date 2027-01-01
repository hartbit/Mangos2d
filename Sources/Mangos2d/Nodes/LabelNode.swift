import SDL
import SDLTTF
import Foundation

/// A drawable node that displays text using TTF fonts.
///
/// `LabelNode` renders text with customizable properties like color, alignment, and wrapping.
///
/// ## Usage
///
/// ```swift
/// let font = try TTFFontCache.shared.addFont(atPath: "font.ttf")
/// let label = LabelNode(ttfFont: font)
/// label.text = "Hello, World!"
/// label.color = .white
/// label.anchorPoint = Point(x: 0.5, y: 0.5) // Center anchor
///
/// // For wrapped text
/// label.wrapWidth = 200
/// label.horizontalAlignment = .center
/// ```
public class LabelNode: Node, @MainActor RenderableNode {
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
        case bm(BMFont)
    }

    private var _renderComponents: [RenderComponent] = []
    private var _bmSize: Size = .zero
    private var font: Font

    public var anchorPoint: Point = Point(x: 0.5, y: 0.5) {
        didSet {
            if anchorPoint != oldValue {
                switch font {
                case .ttf:
            		updateOffset(of: renderComponents[0])
                case .bm:
                    setRenderComponentsDirty()
                }
            }
        }
    }

    public var renderComponents: [RenderComponent] {
        if _renderComponents.isEmpty {
            switch font {
            case .ttf(let ttfFont):
                _renderComponents = createTTFRenderComponents(from: ttfFont)
            case .bm(let bmFont):
                _renderComponents = createBMRenderComponents(from: bmFont)
            }
        }

        return _renderComponents
    }

    /// The color of the text. Defaults to black for TTF fonts and white for BM fonts.
    public var color: Color {
        didSet {
            if color != oldValue {
                switch font {
                case .ttf:
                    setRenderComponentsDirty()
                case .bm:
                    for component in _renderComponents {
                        component.color = color
                    }
                }
            }
        }
    }

    /// The text to display. Defaults to empty string.
    public var text: String = "" {
        didSet {
            if text != oldValue {
                setRenderComponentsDirty()
            }
        }
    }

    /// The maximum width for text wrapping in points. When nil, text does not wrap.
    public var wrapWidth: Int? = nil {
        didSet {
            if wrapWidth != oldValue {
                setRenderComponentsDirty()
            }
        }
    }

    /// The horizontal alignment for wrapped text. Only affects text when `wrapWidth` is set.
    /// Defaults to `.left`.
    public var horizontalAlignment: HorizontalAlignment = .left {
        didSet {
            if horizontalAlignment != oldValue {
                setRenderComponentsDirty()
            }
        }
    }

    public var size: Size {
        switch font {
        case .ttf:
            return renderComponents[0].size
        case .bm:
            return _bmSize
        }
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
            if lineSpacing != oldValue {
                setRenderComponentsDirty()
            }
        }
    }

    /// The TTF font used to render the text.
    public var ttfFont: TTFFont? {
        get {
            switch font {
            case .ttf(let ttfFont):
                return ttfFont
            case .bm:
                return nil
            }
        }
        set {
            if let newValue {
                font = .ttf(newValue)
                setRenderComponentsDirty()
            }
        }
    }

    /// The bitmap font used to render the text.
    public var bmFont: BMFont? {
        get {
            switch font {
            case .bm(let bmFont):
                return bmFont
            case .ttf:
                return nil
            }
        }
        set {
            if let newValue {
                font = .bm(newValue)
                setRenderComponentsDirty()
            }
        }
    }

    /// Creates a label node with the specified TTF font.
    /// - Parameter ttfFont: The TTF font to use for text rendering.
    public init(ttfFont: TTFFont) {
        font = .ttf(ttfFont)
        lineSpacing = sdl.getFontLineSkip(ttfFont.sdlFont)
        // TODO: Support letter spacing once v3.4 of SDL_TTF is out.
        // letterSpacing = try! sdlCall(TTF_GetFontCharSpacing(ttfFont.sdlFont))
        color = .black
        super.init()
    }

    /// Creates a label node by loading a TTF font from the specified path.
    /// - Parameter path: The path to the TTF font file.
    /// - Note: The font is loaded through the `TTFFontCache`.
    /// - Throws: An ``AssetError`` if the font cannot be loaded from the specified path.
    public convenience init(ttfFontAtPath path: String) throws {
        self.init(ttfFont: try TTFFontCache.shared.addFont(atPath: path))
    }

    public init(bmFont: BMFont) {
        font = .bm(bmFont)
        lineSpacing = 0
        color = .white
        super.init()
    }

    /// Creates a label node by loading a bitmap font from the specified path.
    /// - Parameter path: The path to the bitmap font file.
    /// - Note: The font is loaded through the `BMFontCache`.
    /// - Throws: An ``AssetError`` if the font cannot be loaded from the specified path.
    public convenience init(bmFontAtPath path: String) throws {
        self.init(bmFont: try BMFontCache.shared.addFont(atPath: path))
    }

    private func setRenderComponentsDirty() {
        _renderComponents = []
        renderQueue?.onComponentsChanged(self)
    }

    private func updateOffset(of renderComponent: RenderComponent) {
        renderComponent.setSizeRelativeOffset(offset: -anchorPoint)
    }

    private func createTTFRenderComponents(from font: TTFFont) -> [RenderComponent] {
        let texture = createTTFTexture(from: font)
        let renderComponent = RenderComponent(texture: texture)
        updateOffset(of: renderComponent)
        return [renderComponent]
    }

    private func createTTFTexture(from font: TTFFont) -> Texture {
        let textSize = sdl.getFontStringSize(font.sdlFont, text: text, wrapWidth: wrapWidth)
        // Capture the values instead of the label, as the texture can outlive it.
        return Texture(size: textSize) { [text, color, wrapWidth, lineSpacing, horizontalAlignment] renderer in
            sdl.setFontLineSkip(font.sdlFont, lineSpacing)
            sdl.setFontWrapAlignment(font.sdlFont, horizontalAlignment.ttfAlignment)
            do {
                let surface = try sdl.renderFont(font.sdlFont, text: text, color: color, wrapWidth: wrapWidth)
                defer { sdl.destroySurface(surface) }
                return renderer.createTexture(from: surface)
            } catch {
                logError("A label can't be drawn: \(error)")
                return nil
            }
        }
    }

    private func createBMRenderComponents(from font: BMFont) -> [RenderComponent] {
        let normalizedText = text.precomposedStringWithCanonicalMapping
        let chars = calculateCharMetrics(for: normalizedText, font: font)
        let breakBehaviors = LineBreaker().findBreakBehaviors(for: normalizedText)
        let lines = breakLines(for: chars, with: breakBehaviors, font: font)
        return createBMRenderComponents(for: lines, font: font)
    }

    /// Calculate the BMFont.Char (if available) for each character in the text and calculate it's advance, including
    /// kerning.
    private func calculateCharMetrics(for text: String, font: BMFont) -> [CharMetric] {
        let scaleFactor = Double(font.contentScaleFactor)
        return text
            // Get unicode scalars.
            .unicodeScalars
            // Zip each scalar with the next one (necessary for kerning calculations).
            .zipWithNext()
            // Map to a CharComponent structure.
            .map { (scalar, nextScalar) in
                let char = bmChar(for: scalar, font: font)
                let advance = char.map { char in
                    let kerning = nextScalar.map { font.kerning(between: scalar, and: $0) } ?? 0
                    return (Double(char.xadvance) + Double(kerning)) / scaleFactor
                } ?? 0
                return CharMetric(char: char, advance: advance)
            }
    }

    /// Breaks the characters into lines using the computed break behaviors.
    private func breakLines(for charMetrics: [CharMetric], with breakBehaviors: [BreakBehavior], font: BMFont) -> [LineMetric] {
        guard !charMetrics.isEmpty else { return [] }

        var lines: [LineMetric] = []

        var index = 0
        var cursorX = 0.0
        var lineWidth = 0.0
        var lineStartIndex = 0
        var lastBreakOpportunityIndex = 0
        var lastBreakOpportunityLineWidth = 0.0
        let scaleFactor = Double(font.contentScaleFactor)

        func addLine(to index: Int, width: Double) {
            lines.append(LineMetric(chars: charMetrics[lineStartIndex...index], width: width))
            cursorX = 0
            lineStartIndex = index + 1
        }

        // Iterate over each character.
        while index < charMetrics.count {
            let metric = charMetrics[index]
            let breakBehavior = breakBehaviors[index + 1]

            // Update line width, only if the current character is not whitespace.
            // Whitespace at the end of lines don't contribute to line width.
            if let char = metric.char, !char.id.properties.isWhitespace {
                lineWidth = cursorX + Double(char.xoffset) / scaleFactor + Double(char.width) / scaleFactor
            }

            let needsWrapping = wrapWidth.map { lineWidth > Double($0) } ?? false

            // If we need to wrap and there is a previous break opportunity on this line,
            if needsWrapping && lastBreakOpportunityIndex >= lineStartIndex {
                // Wrap at that break opportunity,
                addLine(to: lastBreakOpportunityIndex, width: lastBreakOpportunityLineWidth)
                // Reset index to the next character after break.
                index = lineStartIndex
            }
            // Otherwise, if we have a mandatory break, or a break opportunity and we need to wrap,
            else if breakBehavior == .mandatory || (breakBehavior == .opportunity && needsWrapping) {
                // Break here.
                addLine(to: index, width: lineWidth)
                index += 1
            } else {
                // Remember break opportunity for later.
                if breakBehavior == .opportunity {
                    lastBreakOpportunityIndex = index
                    lastBreakOpportunityLineWidth = lineWidth
                }

                cursorX += metric.advance
                index += 1
            }
        }

        // Add the last line if there are remaining characters.
        if lineStartIndex < charMetrics.count {
            lines.append(LineMetric(chars: charMetrics[lineStartIndex...charMetrics.count - 1], width: lineWidth))
        }

        return lines
    }

    private func createBMRenderComponents(for lines: [LineMetric], font: BMFont) -> [RenderComponent] {
        let scaleFactor = Double(font.contentScaleFactor)
        let scaledLineHeight = Double(font.common.lineHeight) / scaleFactor
        let width = wrapWidth.map(Double.init) ?? lines.lazy.map { $0.width }.max() ?? 0
        let height = Double(lines.count) * scaledLineHeight + Double(max(lines.count - 1, 0)) * Double(lineSpacing)
        _bmSize = Size(width: width, height: height)

        // Apply anchor point.
        let anchorOffset = Point(
            x: -_bmSize.width * anchorPoint.x,
            y: -_bmSize.height * anchorPoint.y
        )

        var components: [RenderComponent] = []
        var cursor = Point(x: 0, y: 0)
        let yAdvance = scaledLineHeight + Double(lineSpacing)

        for line in lines {
            cursor.x = 0

            // Add starting space for horizontal alignment.
            if let wrapWidth {
                switch horizontalAlignment {
                case .left:
                    break
                case .center:
                    cursor.x = (Double(wrapWidth) - line.width) / 2
                case .right:
                    cursor.x = Double(wrapWidth) - line.width
                }
            }

            for metric in line.chars {
                if let char = metric.char, char.width > 0 {
                    let texturePath = font.pagePaths[Int(char.page)]
                    let spriteFrame = SpriteFrame(
                        texturePath: texturePath,
                        frame: Rect(
                            x: Double(char.x),
                            y: Double(char.y),
                            width: Double(char.width),
                            height: Double(char.height)
                        ),
                        rotated: false,
                        offset: .zero,
                        originalSize: Size(
                            width: Double(char.width),
                            height: Double(char.height)
                        ),
                        contentScaleFactor: font.contentScaleFactor
                    )

                    let component = RenderComponent(spriteFrame: spriteFrame)
                    component.color = self.color
                    component.offset = Point(
                        x: cursor.x + Double(char.xoffset) / scaleFactor + anchorOffset.x,
                        y: cursor.y + Double(char.yoffset) / scaleFactor + anchorOffset.y
                    )
                    components.append(component)
                }

                cursor.x += metric.advance
            }

            cursor.y += yAdvance
        }

        return components
    }

    private func bmChar(for scalar: Unicode.Scalar, font: BMFont) -> BMFont.Char? {
        guard scalar.properties.generalCategory != .control else {
            return nil
        }

        guard let char = font.chars[scalar] else {
            logWarn("Character '\(Character(scalar))' (U+\(String(scalar.value, radix: 16, uppercase: true))) not found in font")
            return font.invalidChar ?? font.chars["?"]
        }

        return char
    }
}

fileprivate struct CharMetric {
    let char: BMFont.Char?
    let advance: Double
}

fileprivate struct LineMetric {
    let chars: [CharMetric].SubSequence
    let width: Double
}

extension Sequence {
    func zipWithNext() -> AnySequence<(Element, Element?)> {
        AnySequence {
            var it = makeIterator()
            var current = it.next()

            return AnyIterator<(Element, Element?)> {
                guard let value = current else { return nil }
                let next = it.next()
                current = next
                return (value, next)
            }
        }
    }
}
