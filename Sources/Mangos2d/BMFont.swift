import SystemPackage
import Foundation
import Parsing

public struct BMFont: Equatable, Sendable {
    public struct Info: Equatable, Sendable {
        public enum Charset: Equatable, Sendable {
            case ansi
            case `default`
            case symbol
            case mac
            case shiftJIS
            case hangul
            case johab
            case gb2312
            case chineseBig5
            case greek
            case turkish
            case vietnamese
            case hebrew
            case arabic
            case baltic
            case russian
            case thai
            case eastEurope
            case oem
            case other(UInt8)
        }

        public struct Padding: Equatable, Sendable {
            public let top: UInt8
            public let right: UInt8
            public let bottom: UInt8
            public let left: UInt8
        }

        public struct Spacing: Equatable, Sendable {
            public let horizontal: UInt8
            public let vertical: UInt8
        }

        /// The name of the true type font.
        public let face: String

        /// The size of the true type font.
        public let size: UInt16

        /// Whether the font it bold.
        public let bold: Bool

        /// Whether the font is italic.
        public let italic: Bool

        /// The character set used to represent characters.
        public let charset: Charset?

        /// Whether the characters use unicode code points.
        public let unicode: Bool

        /// The percentage font height stretch (100 means no stretch).
        public let stretchH: UInt16

        /// Whether smoothing was turned on.
        public let smooth: Bool

        /// The supersampling level used (1 means no supersampling was used).
        public let aa: UInt8

        /// The padding for each character.
        public let padding: Padding

        /// The spacing for each character.
        public let spacing: Spacing

        /// The outline thickness for the characters.
        public let outline: UInt8?
    }

    public struct Common: Equatable, Sendable {
        public enum ChannelContent: UInt8, Equatable, Sendable {
            case glyph = 0
            case outline = 1
            case glyphAndOutline = 2
            case zero = 3
            case one = 4
        }

        /// The distance in pixels between each line of text.
        public let lineHeight: UInt16

        /// The number of pixels from the absolute top of the line to the base of the characters.
        public let base: UInt16

        /// The width of the texture, normally used to scale the character image.
        public let scaleW: UInt16

        /// The height of the texture, normally used to scale the character image.
        public let scaleH: UInt16

        /// The number of texture pages included in the font.
        public let pages: UInt16

        /// Whether the monochrome characters have been packed into each of the texture channels. In this case alphaChnl describes what is stored in each channel.
        public let packed: Bool

        /// Alpha channel contents.
        public let alphaChnl: ChannelContent?

        /// Red channel contents.
        public let redChnl: ChannelContent?

        /// Green channel contents.
        public let greenChnl: ChannelContent?

        /// Blue channel contents.
        public let blueChnl: ChannelContent?
    }

    public struct Char: Equatable, Sendable {
        public struct Channel: OptionSet, Sendable {
            public let rawValue: UInt8

            public init(rawValue: UInt8) {
                self.rawValue = rawValue
            }

            public static let blue = Channel(rawValue: 1 << 0)
            public static let green = Channel(rawValue: 1 << 1)
            public static let red = Channel(rawValue: 1 << 2)
            public static let alpha = Channel(rawValue: 1 << 3)
            public static let all: Channel = [.blue, .green, .red, .alpha]
        }

        /// Character id.
        public let id: Unicode.Scalar

        /// The x-position of the character in the texture.
        public let x: UInt16

        /// The y-position of the character in the texture.
        public let y: UInt16

        /// The width of the character in the texture.
        public let width: UInt16

        /// The height of the character in the texture.
        public let height: UInt16

        /// The x-offset to be applied when rendering.
        public let xoffset: Int16

        /// The y-offset to be applied when rendering.
        public let yoffset: Int16

        /// Horizontal advance after the character.
        public let xadvance: Int16

        /// The index in ``BMFont/pagePaths`` of the page where the character image is found.
        public internal(set) var page: UInt8

        /// Texture channel where the chracter image is found.
        public let chnl: Channel

        /// The character.
        public let letter: Character?
    }

    public struct Kerning: Equatable, Sendable {
        /// The first character id.
        public let first: Unicode.Scalar

        // The second character id.
        public let second: Unicode.Scalar

        /// The amount of kerning.
        public let amount: Int16
    }

    public struct KerningPair: Equatable, Hashable, Sendable {
        /// The first character.
        public let first: Unicode.Scalar

        /// The second character.
        public let second: Unicode.Scalar

        public init(first: Unicode.Scalar, second: Unicode.Scalar) {
            self.first = first
            self.second = second
        }
    }

    public let info: Info
    public let common: Common

    /// The paths of the images, ordered by page id.
    public let pagePaths: [String]

    public let chars: [Unicode.Scalar: Char]

    /// The glyph to draw for characters that aren't in the font, if it has one.
    /// Its id is U+FFFD (replacement character).
    public let invalidChar: Char?

    public let kernings: [KerningPair: Kerning]
    public let contentScaleFactor: Int

    public func kerning(between scalar: Unicode.Scalar, and nextScalar: Unicode.Scalar) -> Int16 {
        let kerningPair = BMFont.KerningPair(first: scalar, second: nextScalar)
        return kernings[kerningPair]?.amount ?? 0
    }
}

//MARK: - Text Format

extension BMFont {
    private struct BoolIntParser: Parser {
        var body: some Parser<Substring, Bool> {
            UInt8.parser().map { $0 == 1 }
        }
    }

    private struct KeyParser: Parser {
        var body: some Parser<Substring, Substring> {
            // Stop at the end of the line, or a trailing space would merge the line with the next one.
            Prefix { $0 != "=" && !$0.isNewline }
        }
    }

    private struct ValueParser: Parser {
        var body: some Parser<Substring, Substring> {
            OneOf {
                // The quote character, which isn't escaped: `letter="""`.
                "\"\"\"".map { "\""[...] }
                Parse {
                  "\""
                  Prefix { $0 != "\"" }
                  "\""
                }
                Prefix { $0 != " " && !$0.isNewline }
            }
        }
    }

    private struct KeyValueParser: Parser {
        var body: some Parser<Substring, (Substring, Substring)> {
            KeyParser()
            "="
            ValueParser()
        }
    }

    private struct Line: Parser {
        let name: String

        init(_ name: String) {
            self.name = name
        }

        var body: some Parser<Substring, [Substring: Substring]> {
            name
            Whitespace(.horizontal)
            Many {
                KeyValueParser()
            } separator: {
                Whitespace(1..., .horizontal)
            } terminator: {
                Whitespace()
            }.map { properties in
                Dictionary(keepingLast: properties) { "Bitmap font: property \($0) in a \(name) line" }
            }
        }
    }

    private struct ChannelContentParser: Parser {
        var body: some Parser<Substring, Common.ChannelContent> {
            UInt8.parser().compactMap { Common.ChannelContent(rawValue: $0) }
        }
    }

    private struct ScalarParser: Parser {
        var body: some Parser<Substring, Unicode.Scalar> {
            UInt32.parser().compactMap { Unicode.Scalar($0) }
        }
    }

    private struct CharsetParser: Parser {
        var body: some Parser<Substring, Info.Charset> {
            OneOf {
                "ANSI".map { Info.Charset.ansi }
                "DEFAULT".map { Info.Charset.default }
                "SYMBOL".map { Info.Charset.symbol }
                "MAC".map { Info.Charset.mac }
                "SHIFTJIS".map { Info.Charset.shiftJIS }
                "HANGUL".map { Info.Charset.hangul }
                "JOHAB".map { Info.Charset.johab }
                "GB2312".map { Info.Charset.gb2312 }
                "CHINESEBIG5".map { Info.Charset.chineseBig5 }
                "GREEK".map { Info.Charset.greek }
                "TURKISH".map { Info.Charset.turkish }
                "VIETNAMESE".map { Info.Charset.vietnamese }
                "HEBREW".map { Info.Charset.hebrew }
                "ARABIC".map { Info.Charset.arabic }
                "BALTIC".map { Info.Charset.baltic }
                "RUSSIAN".map { Info.Charset.russian }
                "THAI".map { Info.Charset.thai }
                "EASTEUROPE".map { Info.Charset.eastEurope }
                "OEM".map { Info.Charset.oem }
                UInt8.parser().map { Info.Charset.other($0) }
            }
        }
    }

    private struct Property<Value: Parser>: Parser where Value.Input == Substring {
        @usableFromInline
        let name: String

        @usableFromInline
        let defaultValue: Value.Output?

        @usableFromInline
        let valueParser: Value

        @inlinable
        init(
            _ name: String,
            default defaultValue: Value.Output? = nil,
            @ParserBuilder<Substring> _ value: () -> Value
        ) {
            self.defaultValue = defaultValue
            self.name = name
            self.valueParser = value()
        }

        @inlinable
        init<C>(
            _ name: String,
            _ value: C,
            default defaultValue: Value.Output? = nil
        ) where Value == Parsers.MapConversion<Parsers.ReplaceError<Rest<Substring>>, C> {
            self.defaultValue = defaultValue
            self.name = name
            self.valueParser = Rest().replaceError(with: "").map(value)
        }

        @inlinable
        init(
            _ name: String,
            default defaultValue: Value.Output? = nil
        ) where Value == Parsers.MapConversion<Parsers.ReplaceError<Rest<Substring>>, Conversions.SubstringToString> {
            self.defaultValue = defaultValue
            self.name = name
            self.valueParser = Rest().replaceError(with: "").map(.string)
        }

        @inlinable
        func parse(_ input: inout [Substring: Substring]) throws -> Value.Output {
            let subtringName = name[...]
            guard let value = input[subtringName] else {
                guard let defaultValue = self.defaultValue else {
                    throw BMFontError(message: "missing property \(name)")
                }
                return defaultValue
            }

            var mutableValue = value
            let output = try self.valueParser.parse(&mutableValue)
            input[subtringName] = nil
            return output
        }
    }

    /// A property that can be absent, but throws if it's present and invalid, unlike `Property(...).optional()`.
    private struct OptionalProperty<Value: Parser>: Parser where Value.Input == Substring {
        let name: String
        let valueParser: Value

        init(_ name: String, @ParserBuilder<Substring> _ value: () -> Value) {
            self.name = name
            self.valueParser = value()
        }

        func parse(_ input: inout [Substring: Substring]) throws -> Value.Output? {
            guard input[name[...]] != nil else { return nil }
            return try Property(name) { valueParser }.parse(&input)
        }
    }

    private struct PaddingParser: Parser {
        var body: some Parser<Substring, Info.Padding> {
            Many(4) {
                UInt8.parser()
            } separator: {
                ","
            }.map {
                Info.Padding(top: $0[0], right: $0[1], bottom: $0[2], left: $0[3])
            }
        }
    }

    private struct SpacingParser: Parser {
        var body: some Parser<Substring, Info.Spacing> {
            Many(2) {
                UInt8.parser()
            } separator: {
                ","
            }.map {
                Info.Spacing(horizontal: $0[0], vertical: $0[1])
            }
        }
    }

    private struct InfoLine: Parser {
        var body: some Parser<Substring, Info> {
            Line("info").pipe {
                Property("face")
                // BMFont writes a negative size when its "Match char height" option is on. It only affects how the font
                // was generated, so drop the sign.
                Property("size") { Int.parser().compactMap { UInt16(exactly: $0.magnitude) } }
                Property("bold") { BoolIntParser() }
                Property("italic") { BoolIntParser() }
                Property("charset") { CharsetParser() }.optional()
                Property("unicode") { BoolIntParser() }
                Property("stretchH") { UInt16.parser() }
                Property("smooth", default: false) { BoolIntParser() }
                Property("aa") { UInt8.parser() }
                Property("padding") { PaddingParser() }
                Property("spacing") { SpacingParser() }
                Property("outline") { UInt8.parser() }.optional()
            }.map {
                Info(
                    face: $0.0,
                    size: $0.1,
                    bold: $0.2,
                    italic: $0.3,
                    charset: $0.4,
                    unicode: $0.5,
                    stretchH: $0.6,
                    smooth: $0.7,
                    aa: $0.8,
                    padding: $0.9,
                    spacing: $0.10,
                    outline: $0.11
                )
            }
        }
    }

    private struct CommonLine: Parser {
        var body: some Parser<Substring, Common> {
            Line("common").pipe {
                Property("lineHeight") { UInt16.parser() }
                Property("base") { UInt16.parser() }
                Property("scaleW") { UInt16.parser() }
                Property("scaleH") { UInt16.parser() }
                Property("pages") { UInt16.parser() }
                Property("packed", default: false) { BoolIntParser() }
                OptionalProperty("alphaChnl") { ChannelContentParser() }
                OptionalProperty("redChnl") { ChannelContentParser() }
                OptionalProperty("greenChnl") { ChannelContentParser() }
                OptionalProperty("blueChnl") { ChannelContentParser() }
            }.map {
                Common(
                    lineHeight: $0.0,
                    base: $0.1,
                    scaleW: $0.2,
                    scaleH: $0.3,
                    pages: $0.4,
                    packed: $0.5,
                    alphaChnl: $0.6,
                    redChnl: $0.7,
                    greenChnl: $0.8,
                    blueChnl: $0.9
                )
            }
        }
    }

    private struct PageLine: Parser {
        var body: some Parser<Substring, (Int?, String)> {
            Line("page").pipe {
                OptionalProperty("id") { Int.parser() }
                Property("file")
            }
        }
    }

    private struct PageLines: Parser {
        var body: some Parser<Substring, [(Int?, String)]> {
            Many {
                PageLine()
            }
        }
    }

    private struct CharIdParser: Parser {
        var body: some Parser<Substring, Unicode.Scalar?> {
            OneOf {
                // The glyph for invalid characters, which has no unicode scalar.
                Parse {
                    "-1"
                    End()
                }.map { Unicode.Scalar?.none }
                ScalarParser().map { Unicode.Scalar?.some($0) }
            }
        }
    }

    /// The id is `nil` for the invalid character glyph.
    private typealias IdentifiedChar = (id: Unicode.Scalar?, char: Char)

    private struct CharLine: Parser {
        var body: some Parser<Substring, IdentifiedChar> {
            Line("char").pipe {
                Property("id") { CharIdParser() }
                Property("x") { UInt16.parser() }
                Property("y") { UInt16.parser() }
                Property("width") { UInt16.parser() }
                Property("height") { UInt16.parser() }
                Property("xoffset") { Int16.parser() }
                Property("yoffset") { Int16.parser() }
                Property("xadvance") { Int16.parser() }
                Property("page") { UInt8.parser() }
                Property("chnl") { UInt8.parser().map(.representing(Char.Channel.self)) }
                OptionalProperty("letter") { First() }
            }.map {
                (id: $0.0, char: Char(
                    id: $0.0 ?? "\u{FFFD}",
                    x: $0.1,
                    y: $0.2,
                    width: $0.3,
                    height: $0.4,
                    xoffset: $0.5,
                    yoffset: $0.6,
                    xadvance: $0.7,
                    page: $0.8,
                    chnl: $0.9,
                    letter: $0.10
                ))
            }
        }
    }

    private struct CharLines: Parser {
        var body: some Parser<Substring, [IdentifiedChar]> {
            Skip {
                Optionally {
                    Line("chars")
                }
            }
            Many {
                CharLine()
            }
        }
    }

    private struct KerningLine: Parser {
        var body: some Parser<Substring, Kerning> {
            Line("kerning").pipe {
                Property("first") { ScalarParser() }
                Property("second") { ScalarParser() }
                Property("amount") { Int16.parser() }
            }.map {
                Kerning(
                    first: $0.0,
                    second: $0.1,
                    amount: $0.2
                )
            }
        }
    }

    private struct KerningLines: Parser {
        var body: some Parser<Substring, [Kerning]> {
            Skip {
                Optionally {
                    Line("kernings")
                }
            }
            Many {
                KerningLine()
            }
        }
    }

    private struct BMFontParser: Parser {

        var body: some Parser<Substring, (Info, Common, [(Int?, String)], [IdentifiedChar], [Kerning])> {
            Parse {
                InfoLine()
                CommonLine()
                PageLines()
                CharLines()
                KerningLines()
            }
        }
    }

    internal init(path: String, contentScaleFactor: Int = 1) throws {
        self = try loadingAsset(at: path) {
            guard let text = String(data: try sdl.loadFile(at: path), encoding: .utf8) else {
                throw BMFontError(message: "the file isn't valid UTF-8")
            }

            let dir = FilePath(path).removingLastComponent().string
            let font = try BMFont(text: text, dir: dir, contentScaleFactor: contentScaleFactor, path: path)
            // The images are only loaded once they are drawn, which is too late to handle an error.
            for pagePath in font.pagePaths where sdl.getPathInfo(at: pagePath) == nil {
                throw BMFontError(message: "the image \(pagePath) doesn't exist")
            }
            return font
        }
    }

    /// - Parameter path: The path of the font, only used to log warnings.
    internal init(text: String, dir: String, contentScaleFactor: Int = 1, path: String = "BMFont") throws {
        let (info, common, pages, chars, kernings) = try BMFontParser().parse(text[...])

        // Characters refer to pages by id. The format allows any id, so replace them with indices in `pagePaths`.
        let pagesById = pages.enumerated().map { index, page in (page.0 ?? index, page.1) }
        let sortedPages = Dictionary(keepingLast: pagesById) { "\(path): page \($0)" }.sorted { $0.key < $1.key }
        let pageIndices = Dictionary(uniqueKeysWithValues: zip(sortedPages.map(\.key), sortedPages.indices))
        let describeChar = { (id: Unicode.Scalar?) in
            id.map { "character \($0.value)" } ?? "the invalid character glyph"
        }
        let indexedChars = try chars.map { id, char in
            guard let index = pageIndices[Int(char.page)].flatMap(UInt8.init(exactly:)) else {
                throw BMFontError(message: "\(describeChar(id)) is on page \(char.page), which doesn't exist")
            }
            var char = char
            char.page = index
            return (id, char)
        }
        var charsById = Dictionary(keepingLast: indexedChars) { "\(path): \(describeChar($0))" }
        let invalidChar = charsById.removeValue(forKey: nil)

        let fontDir = FilePath(dir)
        self.init(
            info: info,
            common: common,
            pagePaths: sortedPages.map { fontDir.appending($0.value).string },
            chars: Dictionary(uniqueKeysWithValues: charsById.values.map { ($0.id, $0) }),
            invalidChar: invalidChar,
            kernings: Dictionary(
                keepingLast: kernings.map { (KerningPair(first: $0.first, second: $0.second), $0) }
            ) { "\(path): kerning \($0.first.value)-\($0.second.value)" },
            contentScaleFactor: contentScaleFactor
        )
    }
}

extension Dictionary {
    /// Creates a dictionary from pairs with duplicate keys, by keeping the last one and logging a warning.
    fileprivate init(keepingLast pairs: [(Key, Value)], describe: (Key) -> String) {
        self.init(minimumCapacity: pairs.count)
        for (key, value) in pairs where updateValue(value, forKey: key) != nil {
            logWarn("\(describe(key)) is a duplicate, so it replaces the previous one")
        }
    }
}

extension Parser {
    @inlinable
    func optional() -> Parsers.ReplaceError<Parsers.Map<Self, Output?>> {
        map { Output?.some($0) }.replaceError(with: nil)
    }
}

struct BMFontError: Error, CustomStringConvertible {
    let message: String

    var description: String { message }
}
