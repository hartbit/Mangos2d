import Foundation

// Pinned Unicode character properties for `LineBreaker`.
//
// These replace the previous live lookups against ICU (`u_getIntPropertyValue`)
// and the Swift standard library (`Unicode.Scalar.Properties`). Both of those
// sources are version-unpinned — ICU tracks the macOS SDK / Android toolchain
// and the stdlib tracks the Swift version — so their answers drift with the
// build environment and can differ between iOS and Android. Line breaking must
// match the rule set in `LineBreaker` (UAX #14, TR14-55) exactly, so the
// property data is pinned here to a specific Unicode version instead.
//
// The raw tables live in `UnicodeTables.generated.swift`, produced from the
// vendored UCD files by `swift run UnicodeTableGenerator`. See that target and
// `Docs`/the bump procedure before changing the pinned version.

/// Line_Break property value. Raw values mirror ICU's `ULineBreak` numbering so
/// the generator's abbreviation map and this enum stay trivially aligned.
enum LineBreakClass: UInt8 {
    case XX = 0, AI = 1, AL = 2, B2 = 3, BA = 4, BB = 5, BK = 6, CB = 7
    case CL = 8, CM = 9, CR = 10, EX = 11, GL = 12, HY = 13, ID = 14, IN = 15
    case IS = 16, LF = 17, NS = 18, NU = 19, OP = 20, PO = 21, PR = 22, QU = 23
    case SA = 24, SG = 25, SP = 26, SY = 27, ZW = 28, NL = 29, WJ = 30, H2 = 31
    case H3 = 32, JL = 33, JT = 34, JV = 35, CP = 36, CJ = 37, HL = 38, RI = 39
    case EB = 40, EM = 41, ZWJ = 42, AK = 43, AP = 44, AS = 45, VF = 46, VI = 47
    case HH = 48
}

/// East_Asian_Width property value.
enum EastAsianWidthClass: UInt8 {
    case N = 0, A = 1, H = 2, W = 3, F = 4, Na = 5
}

/// General_Category, reduced to only the values the line breaking algorithm
/// inspects (nonspacing/spacing marks for LB1, initial/final punctuation for the
/// quotation rules, unassigned for LB30b). Everything else is `other`.
enum GeneralCategoryClass: UInt8 {
    case other = 0, Mn = 1, Mc = 2, Pi = 3, Pf = 4, Cn = 5
}

/// Read-only accessors over the pinned, generated property tables.
enum UnicodeTables {
    static func lineBreak(_ scalar: Unicode.Scalar) -> LineBreakClass {
        LineBreakClass(rawValue: lookup(scalar.value, in: lineBreakTable)) ?? .XX
    }

    static func eastAsianWidth(_ scalar: Unicode.Scalar) -> EastAsianWidthClass {
        EastAsianWidthClass(rawValue: lookup(scalar.value, in: eastAsianWidthTable)) ?? .N
    }

    static func generalCategory(_ scalar: Unicode.Scalar) -> GeneralCategoryClass {
        GeneralCategoryClass(rawValue: lookup(scalar.value, in: generalCategoryTable)) ?? .other
    }

    static func extendedPictographic(_ scalar: Unicode.Scalar) -> Bool {
        lookup(scalar.value, in: extendedPictographicTable) != 0
    }

    // MARK: Decoded tables (lazily materialized once)

    private static let lineBreakTable = decode(lineBreakTableBase64)
    private static let eastAsianWidthTable = decode(eastAsianWidthTableBase64)
    private static let generalCategoryTable = decode(generalCategoryTableBase64)
    private static let extendedPictographicTable = decode(extendedPictographicTableBase64)

    /// Decodes a base64 blob into packed run entries `(start << 8) | value`.
    /// Reconstructs each `UInt32` from explicit little-endian bytes so the result
    /// is independent of host endianness.
    private static func decode(_ base64: String) -> [UInt32] {
        guard let data = Data(base64Encoded: base64) else { return [] }
        let bytes = [UInt8](data)
        var runs = [UInt32]()
        runs.reserveCapacity(bytes.count / 4)
        var index = 0
        while index + 3 < bytes.count {
            let value = UInt32(bytes[index])
                | (UInt32(bytes[index + 1]) << 8)
                | (UInt32(bytes[index + 2]) << 16)
                | (UInt32(bytes[index + 3]) << 24)
            runs.append(value)
            index += 4
        }
        return runs
    }

    /// Returns the raw property value for `scalar`: the value of the run whose
    /// start is the greatest one `<= scalar`. The generated tables tile the whole
    /// code space starting at U+0000, so a match always exists.
    private static func lookup(_ scalar: UInt32, in table: [UInt32]) -> UInt8 {
        var low = 0
        var high = table.count
        while low < high {
            let mid = (low + high) / 2
            if (table[mid] >> 8) <= scalar {
                low = mid + 1
            } else {
                high = mid
            }
        }
        guard low > 0 else { return 0 }
        return UInt8(table[low - 1] & 0xFF)
    }
}
