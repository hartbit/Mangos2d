import Foundation
#if canImport(ICU)
import ICU
#else
import _FoundationICU
#endif

/// Represents the break behavior at a position between characters
internal enum BreakBehavior: String, Equatable, CustomStringConvertible {
    /// Must break (e.g., after newline - BK, CR, LF, NL)
    case mandatory = "!"
    /// Can break (break opportunity allowed by Unicode rules)
    case opportunity = "÷"
    /// Cannot break (prohibited by Unicode rules)
    case prohibited = "×"

    var description: String {
        rawValue
    }
}

/// Implements the [Unicode Line Breaking Algorithm (TR14-55)](https://www.unicode.org/reports/tr14/tr14-55.html)
/// Returns break behavior between characters, not actual line breaks
internal struct LineBreaker {
    /// Returns break behavior at each position in the string
    /// - Parameter text: String to analyze
    /// - Returns: Array of BreakBehavior with count = text.unicodeScalars.count + 1
    ///            result[0] = break before first character
    ///            result[i] = break between character i-1 and i
    ///            result[n] = break after last character
    func findBreakBehaviors(for text: String) -> [BreakBehavior] {
        return findBreakBehaviors(for: text.unicodeScalars)
    }

    /// Returns break behavior at each position in the scalar collection
    /// Generic over any Collection of Unicode.Scalar (String.UnicodeScalarView, Array, etc.)
    func findBreakBehaviors<S: BidirectionalCollection>(
        for scalars: S
    ) -> [BreakBehavior] where S.Element == Unicode.Scalar, S.Index: Hashable {
        func memoize<Output>(_ function: @escaping (Unicode.Scalar) -> Output) -> (Unicode.Scalar) -> Output {
            var cache: [Unicode.Scalar: Output] = [:]
            return { scalar in
                if let cached = cache[scalar] {
                    return cached
                }

                let result = function(scalar)
                cache[scalar] = result
                return result
            }
        }

        let generalCategory = memoize { $0.properties.generalCategory }
        let eastAsianWidth = memoize { scalar in
            let char = UChar32(scalar.value)
            #if canImport(ICU)
            let value = u_getIntPropertyValue(char, UCHAR_EAST_ASIAN_WIDTH)
            #else
            let value = swift_u_getIntPropertyValue(char, UCHAR_EAST_ASIAN_WIDTH)
            #endif
            return UEastAsianWidth(rawValue: UInt32(value))
        }

        let extendedPictographic = memoize { scalar in
            let char = UChar32(scalar.value)
            #if canImport(ICU)
            let value = u_getIntPropertyValue(char, UCHAR_EXTENDED_PICTOGRAPHIC)
            #else
            let value = swift_u_getIntPropertyValue(char, UCHAR_EXTENDED_PICTOGRAPHIC)
            #endif
            return value > 0
        }

        let lineBreak = memoize { scalar -> ULineBreak in
            let char = UChar32(scalar.value)
            #if canImport(ICU)
            let value = u_getIntPropertyValue(char, UCHAR_LINE_BREAK)
            #else
            let value = swift_u_getIntPropertyValue(char, UCHAR_LINE_BREAK)
            #endif
            let lineBreak = ULineBreak(rawValue: UInt32(value))

            // LB1: Assign a line breaking class to each code point of the input. Resolve AI, CB, CJ, SA, SG, and XX into other line breaking classes depending on criteria outside the scope of this algorithm.
            switch lineBreak {
            case .AI, .SG, .XX:
                return .AL
            case .SA:
                if [.nonspacingMark, .spacingMark].contains(generalCategory(scalar)) {
                    return .CM
                } else {
                    return .AL
                }
            case .CJ:
                return .NS
            default:
                return lineBreak
            }
        }

        // Indices of scalars to ignore (related to rule LB9).
        var ignoredIndices: Set<S.Index> = []
        // Indices of scalars to treat as U+0041 A LATIN CAPITAL LETTER A (related to rule LB10).
        var treatedAsAIndices: Set<S.Index> = []

        func atom(_ atom: UAtom, matches index: S.Index) -> Bool {
            let scalar = treatedAsAIndices.contains(index) ? "A" : scalars[index]
            switch atom {
            case .scalar(let s):
                return scalar == s
            case .lineBreak(let lb):
                return lineBreak(scalar) == lb
            case .eastAsianWidth(let eaw):
                return eastAsianWidth(scalar) == eaw
            case .generalCategory(let gc):
                return generalCategory(scalar) == gc
            case .extendedPictographic:
                return extendedPictographic(scalar)
            }
        }

        func _before(_ regex: URegex, _ index: inout S.Index?) -> Bool {
            if let validIndex = index, ignoredIndices.contains(validIndex) {
                index = validIndex > scalars.startIndex ? scalars.index(before: validIndex) : nil
                return _before(regex, &index)
            }

            switch regex {
            case .sot:
                return index == nil
            case .eot:
                fatalError("eot invalid in after regex")
            case .atom(let a):
                guard let validIndex = index else { return false }
                if atom(a, matches: validIndex) {
                    index = validIndex > scalars.startIndex ? scalars.index(before: validIndex) : nil
                    return true
                } else {
                    return false
                }
            case .union(let regexes):
                return regexes.contains { _before($0, &index) }
            case .concat(let regexes):
                var tempIndex = index
                for regex in regexes.reversed() {
                    if !_before(regex, &tempIndex) {
                        return false
                    }
                }
                index = tempIndex
                return true
            case .repeating(let regex):
                while index != nil, _before(regex, &index) {
                }
                return true
            case .not(let regex):
                var tempIndex = index
                if !_before(regex, &tempIndex) {
                    index = tempIndex
                    return true
                } else {
                    return false
                }
            case .and(let lhsRegex, let rhsRegex):
                var lhsIndex = index
                var rhsIndex = index
                if _before(lhsRegex, &lhsIndex) && _before(rhsRegex, &rhsIndex) {
                    index = lhsIndex
                    return true
                } else {
                    return false
                }
            }
        }

        func _after(_ regex: URegex, _ index: inout S.Index) -> Bool {
            switch regex {
            case .sot:
                fatalError("sot invalid in after regex")
            case .eot:
                return index == scalars.endIndex
            case .atom(let a):
                guard index < scalars.endIndex else { return false }
                if atom(a, matches: index) {
                    index = scalars.index(after: index)
                    return true
                } else {
                    return false
                }
            case .union(let regexes):
                return regexes.contains { _after($0, &index) }
            case .concat(let regexes):
                var tempIndex = index
                for regex in regexes {
                    if !_after(regex, &tempIndex) {
                        return false
                    }
                }
                index = tempIndex
                return true
            case .repeating(let regex):
                while index < scalars.endIndex && _after(regex, &index) {
                }
                return true
            case .not(let regex):
                var tempIndex = index
                if !_after(regex, &tempIndex) {
                    index = tempIndex
                    return true
                } else {
                    return false
                }
            case .and(let lhsRegex, let rhsRegex):
                var lhsIndex = index
                var rhsIndex = index
                if _after(lhsRegex, &lhsIndex) && _after(rhsRegex, &rhsIndex) {
                    index = lhsIndex
                    return true
                } else {
                    return false
                }
            }
        }

        // LB2: Never break at the start of text.
        //      sot ×
        return [.prohibited] + scalars.indices.enumerated().map { (index, scalarIndex) in
            let afterIndex = scalars.index(after: scalarIndex)

            // LB3: Always break at the end of text
            //      ! eot
            guard afterIndex < scalars.endIndex else {
                return .opportunity
            }

            func before(_ regex: URegex) -> Bool {
                var index: S.Index? = scalarIndex
                return _before(regex, &index)
            }

            func after(_ regex: URegex) -> Bool {
                var index = afterIndex
                return _after(regex, &index)
            }

            // LB4: Always break after hard line breaks.
            //      BK !
            if before(BK) {
                return .mandatory
            }
            // LB5: Treat CR followed by LF, as well as CR, LF, and NL as hard line breaks.
            //      CR × LF
            else if before(CR) && after(LF) {
                return .prohibited
            }
            //      CR !
            //      LF !
            //      NL !
            else if before(CR | LF | NL) {
                return .mandatory
            }
            // LB6: Do not break before hard line breaks.
            //      × ( BK | CR | LF | NL )
            else if after(BK | CR | LF | NL) {
                return .prohibited
            }
            // LB7: Do not break before spaces or zero width space.
            //      × SP
            //      × ZW
            else if after(SP | ZW) {
                return .prohibited
            }
            // LB8: Break before any character following a zero-width space, even if one or more spaces intervene.
            //      ZW SP* ÷
            else if before(ZW + SP*) {
                return .opportunity
            }
            // LB8a: Do not break after a zero width joiner.
            //      ZWJ ×
            else if before(ZWJ) {
                return .prohibited
            }
            // LB9: Do not break a combining character sequence; treat it as if it has the line breaking class of the base character in all of the following rules. Treat ZWJ as if it were CM.
            //      Treat X (CM | ZWJ)* as if it were X.
            else if before(^(BK | CR | LF | NL | SP | ZW | CM | ZWJ)) && after(CM | ZWJ) {
                ignoredIndices.insert(afterIndex)
                return .prohibited
            }
            // LB10: Treat any remaining combining mark or ZWJ as AL.
            //      Treat any remaining CM or ZWJ as if it had the properties of U+0041 A LATIN CAPITAL LETTER A, that is, Line_Break=AL, General_Category=Lu, East_Asian_Width=Na, Extended_Pictographic=N
            else if before(CM | ZWJ) && after(CM | ZWJ) {
                treatedAsAIndices.insert(scalarIndex)
                return .prohibited
            }

            if before(CM | ZWJ) {
                treatedAsAIndices.insert(scalarIndex)
                // Continue future rules.
            }

            // LB11: Do not break before or after Word joiner and related characters.
            //      × WJ
            if after(WJ) {
                return .prohibited
            }
            //      WJ ×
            else if before(WJ) {
                return .prohibited
            }
            // LB12: Do not break after NBSP and related characters.
            //      GL ×
            else if before(GL) {
                return .prohibited
            }
            // LB12a: Do not break before NBSP and related characters, except after spaces and hyphens.
            //      [^SP BA HY HH] × GL
            else if before(^(SP | BA | HY | HH)) && after(GL) {
                return .prohibited
            }
            // LB13: Do not break before ‘]’ or ‘!’ or ‘/’, even after spaces.
            //      × CL
            //      × CP
            //      × EX
            //      × SY
            else if after(CL | CP | EX | SY) {
                return .prohibited
            }
            // LB14: Do not break after '[', even after spaces.
            //      OP SP* ×
            else if before(OP + SP*) {
                return .prohibited
            }
            // LB15a: Do not break after an unresolved initial punctuation that lies at the start of the line, after a space, after opening punctuation, or after an unresolved quotation mark, even after spaces.
            //      (sot | BK | CR | LF | NL | OP | QU | GL | SP | ZW) [\p{Pi}&QU] SP* ×
            else if before((sot | BK | CR | LF | NL | OP | QU | GL | SP | ZW) + (Pi & QU) + SP*) {
                return .prohibited
            }
            // LB15b: Do not break before an unresolved final punctuation that lies at the end of the line, before a space, before a prohibited break, or before an unresolved quotation mark, even after spaces.
            //      × [\p{Pf}&QU] ( SP | GL | WJ | CL | QU | CP | EX | IS | SY | BK | CR | LF | NL | ZW | eot)
            else if after((Pf & QU) + (SP | GL | WJ | CL | QU | CP | EX | IS | SY | BK | CR | LF | NL | ZW | eot)) {
                return .prohibited
            }
            // LB15c: Break before a decimal mark that follows a space, for instance, in ‘subtract .5’.
            //      SP ÷ IS NU
            else if before(SP) && after(IS + NU) {
                return .opportunity
            }
            // LB15d: Otherwise, do not break before ‘;’, ‘,’, or ‘.’, even after spaces.
            //      × IS
            else if after(IS) {
                return .prohibited
            }
            // LB16: Do not break between closing punctuation and a nonstarter (lb=NS), even with intervening spaces.
            //      (CL | CP) SP* × NS
            else if before((CL | CP) + SP*) && after(NS) {
                return .prohibited
            }
            // LB17: Do not break within ‘——’, even with intervening spaces.
            //      B2 SP* × B2
            else if before(B2 + SP*) && after(B2) {
                return .prohibited
            }
            // LB18: Break after spaces.
            //      SP ÷
            else if before(SP) {
                return .opportunity
            }
            // LB19: Do not break before non-initial unresolved quotation marks, such as ‘ ” ’ or ‘ " ’, nor after non-final unresolved quotation marks, such as ‘ “ ’ or ‘ " ’.
            //      × [ QU - \p{Pi} ]
            else if after(QU - Pi) {
                return .prohibited
            }
            //      [ QU - \p{Pf} ] ×
            else if before(QU - Pf) {
                return .prohibited
            }
            // LB19a: Unless surrounded by East Asian characters, do not break either side of any unresolved quotation marks.
            //      [^$EastAsian] × QU
            else if before(^EastAsian) && after(QU) {
                return .prohibited
            }
            //      × QU ( [^$EastAsian] | eot )
            else if after(QU + (^EastAsian | eot)) {
                return .prohibited
            }
            //      QU × [^$EastAsian]
            else if before(QU) && after(^EastAsian) {
                return .prohibited
            }
            //      ( sot | [^$EastAsian] ) QU ×
            else if before((sot | ^EastAsian) + QU) {
                return .prohibited
            }
            // LB20: Break before and after unresolved CB.
            //      ÷ CB
            else if after(CB) {
                return .opportunity
            }
            //      CB ÷
            else if before(CB) {
                return .opportunity
            }
            // LB20a: Do not break after a word-initial hyphen.
            //      ( sot | BK | CR | LF | NL | SP | ZW | CB | GL ) ( HY | HH ) × ( AL | HL )
            else if before((sot | BK | CR | LF | NL | SP | ZW | CB | GL) + (HY | HH)) && after(AL | HL) {
                return .prohibited
            }
            // LB21: Do not break before hyphen-minus, other hyphens, fixed-width spaces, small kana, and other non-starters, or after acute accents.
            //      × BA
            //      × HY
            //      × NS
            //      × HH
            else if after(BA | HY | NS | HH) {
                return .prohibited
            }
            //      BB ×
            else if before(BB) {
                return .prohibited
            }
            // LB21a: Do not break after the hyphen in Hebrew + Hyphen + non-Hebrew.
            //      HL (HY | HH) × [^HL]
            else if before(HL + (HY | HH)) && after(^HL) {
                return .prohibited
            }
            // LB21b: Do not break between Solidus and Hebrew letters.
            //      SY × HL
            else if before(SY) && after(HL) {
                return .prohibited
            }
            // LB22: Do not break before ellipses.
            //      × IN
            else if after(IN) {
                return .prohibited
            }
            // LB23: Do not break between digits and letters.
            //      (AL | HL) × NU
            else if before(AL | HL) && after(NU) {
                return .prohibited
            }
            //      NU × (AL | HL)
            else if before(NU) && after(AL | HL) {
                return .prohibited
            }
            // LB23a: Do not break between numeric prefixes and ideographs, or between ideographs and numeric postfixes.
            //      PR × (ID | EB | EM)
            else if before(PR) && after(ID | EB | EM) {
                return .prohibited
            }
            //      (ID | EB | EM) × PO
            else if before(ID | EB | EM) && after(PO) {
                return .prohibited
            }
            // LB24: Do not break between numeric prefix/postfix and letters, or between letters and prefix/postfix.
            //      (PR | PO) × (AL | HL)
            else if before(PR | PO) && after(AL | HL) {
                return .prohibited
            }
            //      (AL | HL) × (PR | PO)
            else if before(AL | HL) && after(PR | PO) {
                return .prohibited
            }
            // LB25: Do not break numbers:
            //      NU ( SY | IS )* CL × PO
            //      NU ( SY | IS )* CP × PO
            //      NU ( SY | IS )* CL × PR
            //      NU ( SY | IS )* CP × PR
            else if before(NU + (SY | IS)* + (CL | CP)) && after(PO | PR) {
                return .prohibited
            }
            //      NU ( SY | IS )* × PO
            //      NU ( SY | IS )* × PR
            else if before(NU + (SY | IS)*) && after(PO | PR) {
                return .prohibited
            }
            //      PO × OP NU
            //      PR × OP NU
            else if before(PO | PR) && after(OP + NU) {
                return .prohibited
            }
            //      PO × OP IS NU
            //      PR × OP IS NU
            else if before(PO | PR) && after(OP + IS + NU) {
                return .prohibited
            }
            //      PO × NU
            //      PR × NU
            //      HY × NU
            //      IS × NU
            else if before(PO | PR | HY | IS) && after(NU) {
                return .prohibited
            }
            //      NU ( SY | IS )* × NU
            else if before(NU + (SY | IS)*) && after(NU) {
                return .prohibited
            }
            // LB26: Do not break a Korean syllable.
            //      JL × (JL | JV | H2 | H3)
            else if before(JL) && after(JL | JV | H2 | H3) {
                return .prohibited
            }
            //      (JV | H2) × (JV | JT)
            else if before(JV | H2) && after(JV | JT) {
                return .prohibited
            }
            //      (JT | H3) × JT
            else if before(JT | H3) && after(JT) {
                return .prohibited
            }
            // LB27: Treat a Korean Syllable Block the same as ID.
            //      (JL | JV | JT | H2 | H3) × PO
            else if before(JL | JV | JT | H2 | H3) && after(PO) {
                return .prohibited
            }
            //      PR × (JL | JV | JT | H2 | H3)
            else if before(PR) && after(JL | JV | JT | H2 | H3) {
                return .prohibited
            }
            // LB28: Do not break between alphabetics ("at").
            //      (AL | HL) × (AL | HL)
            else if before(AL | HL) && after(AL | HL) {
                return .prohibited
            }
            // LB28a: Do not break inside the orthographic syllables of Brahmic scripts.
            //      AP × (AK | [◌] | AS)
            else if before(AP) && after(AK | .S("◌") | AS) {
                return .prohibited
            }
            //      (AK | [◌] | AS) × (VF | VI)
            else if before(AK | .S("◌") | AS) && after(VF | VI) {
                return .prohibited
            }
            //      (AK | [◌] | AS) VI × (AK | [◌])
            else if before((AK | .S("◌") | AS) + VI) && after(AK | .S("◌")) {
                return .prohibited
            }
            //      (AK | [◌] | AS) × (AK | [◌] | AS) VF
            else if before(AK | .S("◌") | AS) && after((AK | .S("◌") | AS) + VF) {
                return .prohibited
            }
            // LB29: Do not break between numeric punctuation and alphabetics ("e.g.").
            //      IS × (AL | HL)
            else if before(IS) && after(AL | HL) {
                return .prohibited
            }
            // LB30: Do not break between letters, numbers, or ordinary symbols and opening or closing parentheses.
            //      (AL | HL | NU) × [OP-$EastAsian]
            else if before(AL | HL | NU) && after(OP - EastAsian) {
                return .prohibited
            }
            //      [CP-$EastAsian] × (AL | HL | NU)
            else if before(CP - EastAsian) && after(AL | HL | NU) {
                return .prohibited
            }
            // LB30a: Break between two regional indicator symbols if and only if there are an even number of regional indicators preceding the position of the break.
            //      sot (RI RI)* RI × RI
            else if before(sot + (RI + RI)* + RI) && after(RI) {
                return .prohibited
            }
            //      [^RI] (RI RI)* RI × RI
            else if before(^RI + (RI + RI)* + RI) && after(RI) {
                return .prohibited
            }
            // LB30b: Do not break between an emoji base (or potential emoji) and an emoji modifier.
            //      EB × EM
            else if before(EB) && after(EM) {
                return .prohibited
            }
            //      [\p{Extended_Pictographic}&\p{Cn}] × EM
            else if before(EP & Cn) && after(EM) {
                return .prohibited
            }
            // LB31: Break everywhere else.
            //      ALL ÷
            //      ÷ ALL
            else {
                return .opportunity
            }
        }
    }
}

fileprivate extension ULineBreak {
    static let AI = U_LB_AMBIGUOUS
    static let AK = U_LB_AKSARA
    static let AL = U_LB_ALPHABETIC
    static let AP = U_LB_AKSARA_PREBASE
    static let AS = U_LB_AKSARA_START
    static let B2 = U_LB_BREAK_BOTH
    static let BA = U_LB_BREAK_AFTER
    static let BB = U_LB_BREAK_BEFORE
    static let BK = U_LB_MANDATORY_BREAK
    static let CB = U_LB_CONTINGENT_BREAK
    static let CJ = U_LB_CONDITIONAL_JAPANESE_STARTER
    static let CL = U_LB_CLOSE_PUNCTUATION
    static let CM = U_LB_COMBINING_MARK
    static let CP = U_LB_CLOSE_PARENTHESIS
    static let CR = U_LB_CARRIAGE_RETURN
    static let EB = U_LB_E_BASE
    static let EM = U_LB_E_MODIFIER
    static let EX = U_LB_EXCLAMATION
    static let GL = U_LB_GLUE
    static let H2 = U_LB_H2
    static let H3 = U_LB_H3
    static let HH = U_LB_UNAMBIGUOUS_HYPHEN
    static let HL = U_LB_HEBREW_LETTER
    static let HY = U_LB_HYPHEN
    static let ID = U_LB_IDEOGRAPHIC
    static let IN = U_LB_INSEPARABLE
    static let IS = U_LB_INFIX_NUMERIC
    static let JL = U_LB_JL
    static let JT = U_LB_JT
    static let JV = U_LB_JV
    static let LF = U_LB_LINE_FEED
    static let NL = U_LB_NEXT_LINE
    static let NS = U_LB_NONSTARTER
    static let NU = U_LB_NUMERIC
    static let OP = U_LB_OPEN_PUNCTUATION
    static let PO = U_LB_POSTFIX_NUMERIC
    static let PR = U_LB_PREFIX_NUMERIC
    static let QU = U_LB_QUOTATION
    static let RI = U_LB_REGIONAL_INDICATOR
    static let SA = U_LB_COMPLEX_CONTEXT
    static let SG = U_LB_SURROGATE
    static let SP = U_LB_SPACE
    static let SY = U_LB_BREAK_SYMBOLS
    static let VF = U_LB_VIRAMA_FINAL
    static let VI = U_LB_VIRAMA
    static let WJ = U_LB_WORD_JOINER
    static let XX = U_LB_UNKNOWN
    static let ZW = U_LB_ZWSPACE
    static let ZWJ = U_LB_ZWJ
}

fileprivate extension UEastAsianWidth {
    static let A = U_EA_AMBIGUOUS
    static let F = U_EA_FULLWIDTH
    static let H = U_EA_HALFWIDTH
    static let N = U_EA_NEUTRAL
    static let Na = U_EA_NARROW
    static let W = U_EA_WIDE
}

extension Unicode.Scalar {
    public var lineBreak: ULineBreak {
        #if canImport(ICU)
        return ULineBreak(rawValue: UInt32(u_getIntPropertyValue(UChar32(value), UCHAR_LINE_BREAK)))
        #else
        return ULineBreak(rawValue: UInt32(swift_u_getIntPropertyValue(UChar32(value), UCHAR_LINE_BREAK)))
        #endif
    }

    public var extendedPictographic: Bool {
        #if canImport(ICU)
        return u_getIntPropertyValue(UChar32(value), UCHAR_EXTENDED_PICTOGRAPHIC) > 0
        #else
        return swift_u_getIntPropertyValue(UChar32(value), UCHAR_EXTENDED_PICTOGRAPHIC) > 0
        #endif
    }
}

fileprivate enum UAtom {
    case scalar(Unicode.Scalar)
    case lineBreak(ULineBreak)
    case eastAsianWidth(UEastAsianWidth)
    case generalCategory(Unicode.GeneralCategory)
    case extendedPictographic
}

fileprivate indirect enum URegex : Sendable {
    case sot
    case eot
    case atom(UAtom)
    case union([URegex])
    case concat([URegex])
    case repeating(URegex)
    case and(URegex, URegex)
    case not(URegex)
}

extension URegex {
    static func S(_ scalar: Unicode.Scalar) -> Self {
        .atom(.scalar(scalar))
    }

    static func LB(_ lb: ULineBreak) -> Self {
        .atom(.lineBreak(lb))
    }

    static func EA(_ eaw: UEastAsianWidth) -> Self {
        .atom(.eastAsianWidth(eaw))
    }

    static func GC(_ gc: Unicode.GeneralCategory) -> Self {
        .atom(.generalCategory(gc))
    }
}

fileprivate let sot = URegex.sot
fileprivate let eot = URegex.eot

fileprivate let EP = URegex.atom(.extendedPictographic)

fileprivate let AI = URegex.LB(.AI)
fileprivate let AK = URegex.LB(.AK)
fileprivate let AL = URegex.LB(.AL)
fileprivate let AP = URegex.LB(.AP)
fileprivate let AS = URegex.LB(.AS)
fileprivate let B2 = URegex.LB(.B2)
fileprivate let BA = URegex.LB(.BA)
fileprivate let BB = URegex.LB(.BB)
fileprivate let BK = URegex.LB(.BK)
fileprivate let CB = URegex.LB(.CB)
fileprivate let CJ = URegex.LB(.CJ)
fileprivate let CL = URegex.LB(.CL)
fileprivate let CM = URegex.LB(.CM)
fileprivate let CP = URegex.LB(.CP)
fileprivate let CR = URegex.LB(.CR)
fileprivate let EB = URegex.LB(.EB)
fileprivate let EM = URegex.LB(.EM)
fileprivate let EX = URegex.LB(.EX)
fileprivate let GL = URegex.LB(.GL)
fileprivate let H2 = URegex.LB(.H2)
fileprivate let H3 = URegex.LB(.H3)
fileprivate let HH = URegex.LB(.HH)
fileprivate let HL = URegex.LB(.HL)
fileprivate let HY = URegex.LB(.HY)
fileprivate let ID = URegex.LB(.ID)
fileprivate let IN = URegex.LB(.IN)
fileprivate let IS = URegex.LB(.IS)
fileprivate let JL = URegex.LB(.JL)
fileprivate let JT = URegex.LB(.JT)
fileprivate let JV = URegex.LB(.JV)
fileprivate let LF = URegex.LB(.LF)
fileprivate let NL = URegex.LB(.NL)
fileprivate let NS = URegex.LB(.NS)
fileprivate let NU = URegex.LB(.NU)
fileprivate let OP = URegex.LB(.OP)
fileprivate let PO = URegex.LB(.PO)
fileprivate let PR = URegex.LB(.PR)
fileprivate let QU = URegex.LB(.QU)
fileprivate let RI = URegex.LB(.RI)
fileprivate let SA = URegex.LB(.SA)
fileprivate let SG = URegex.LB(.SG)
fileprivate let SP = URegex.LB(.SP)
fileprivate let SY = URegex.LB(.SY)
fileprivate let VF = URegex.LB(.VF)
fileprivate let VI = URegex.LB(.VI)
fileprivate let WJ = URegex.LB(.WJ)
fileprivate let XX = URegex.LB(.XX)
fileprivate let ZW = URegex.LB(.ZW)
fileprivate let ZWJ = URegex.LB(.ZWJ)

fileprivate let Pf = URegex.GC(.finalPunctuation)
fileprivate let Pi = URegex.GC(.initialPunctuation)
fileprivate let Cn = URegex.GC(.unassigned)

fileprivate let EastAsian: URegex = .EA(.F) | .EA(.W) | .EA(.H)

fileprivate func |(lhs: URegex, rhs: URegex) -> URegex {
    switch (lhs, rhs) {
    case let (.union(lhsRegexes), .union(rhsRegexes)):
        return .union(lhsRegexes + rhsRegexes)
    case let (.union(lhsRegexes), _):
        return .union(lhsRegexes + [rhs])
    case let (_, .union(rhsRegexes)):
        return .union([lhs] + rhsRegexes)
    default:
        return .union([lhs, rhs])
    }
}

fileprivate func +(lhs: URegex, rhs: URegex) -> URegex {
    switch (lhs, rhs) {
    case let (.concat(lhsRegexes), .concat(rhsRegexes)):
        return .concat(lhsRegexes + rhsRegexes)
    case let (.concat(lhsRegexes), _):
        return .concat(lhsRegexes + [rhs])
    case let (_, .concat(rhsRegexes)):
        return .concat([lhs] + rhsRegexes)
    default:
        return .concat([lhs, rhs])
    }
}

postfix operator *
fileprivate postfix func *(r: URegex) -> URegex {
    .repeating(r)
}

prefix operator ^
fileprivate prefix func ^(r: URegex) -> URegex {
    .not(r)
}

fileprivate func &(lhs: URegex, rhs: URegex) -> URegex {
    .and(lhs, rhs)
}

fileprivate func -(lhs: URegex, rhs: URegex) -> URegex {
    .and(lhs, .not(rhs))
}

extension ULineBreak {
    @inlinable
    func matches(_ array: ULineBreak...) -> Bool {
        return array.contains(self)
    }
}

extension Optional where Wrapped == ULineBreak {
    @inlinable
    func matches(_ array: ULineBreak?...) -> Bool {
        return array.contains(self)
    }
}

