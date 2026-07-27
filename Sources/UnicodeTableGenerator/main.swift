import Foundation

// Offline code generator for the pinned Unicode property tables consumed by
// `LineBreaker`. It reads the vendored UCD `.txt` files and emits
// `Sources/Mangos2d/Misc/UnicodeTables.generated.swift`.
//
// This is NOT part of any product build — run it by hand only when bumping the
// pinned Unicode version:
//
//     swift run UnicodeTableGenerator
//
// then commit the regenerated `UnicodeTables.generated.swift`. Keeping the
// generated tables in source (rather than a build plugin) means iOS, macOS and
// the bespoke Android `make` pipeline all compile the exact same bytes with no
// extra machinery — which is the whole point of pinning the property source.
//
// The abbreviation -> raw-value maps below MUST stay in sync with the
// `LineBreakClass` / `EastAsianWidthClass` / `GeneralCategoryClass` enums in
// `UnicodeTables.swift`. The conformance test (LineBreakTest.txt) is the
// backstop that catches any drift.

// MARK: - Property value encodings (must match UnicodeTables.swift)

/// Line_Break abbreviation -> raw value (mirrors ICU's ULineBreak numbering).
let lineBreakValues: [String: UInt8] = [
    "XX": 0, "AI": 1, "AL": 2, "B2": 3, "BA": 4, "BB": 5, "BK": 6, "CB": 7,
    "CL": 8, "CM": 9, "CR": 10, "EX": 11, "GL": 12, "HY": 13, "ID": 14, "IN": 15,
    "IS": 16, "LF": 17, "NS": 18, "NU": 19, "OP": 20, "PO": 21, "PR": 22, "QU": 23,
    "SA": 24, "SG": 25, "SP": 26, "SY": 27, "ZW": 28, "NL": 29, "WJ": 30, "H2": 31,
    "H3": 32, "JL": 33, "JT": 34, "JV": 35, "CP": 36, "CJ": 37, "HL": 38, "RI": 39,
    "EB": 40, "EM": 41, "ZWJ": 42, "AK": 43, "AP": 44, "AS": 45, "VF": 46, "VI": 47,
    "HH": 48,
]

/// East_Asian_Width abbreviation -> raw value.
let eastAsianWidthValues: [String: UInt8] = [
    "N": 0, "A": 1, "H": 2, "W": 3, "F": 4, "Na": 5,
]

/// General_Category abbreviation -> raw value. Only the categories the line
/// breaking algorithm inspects are distinguished; everything else collapses to
/// `other` (0).
let generalCategoryValues: [String: UInt8] = [
    "Mn": 1, "Mc": 2, "Pi": 3, "Pf": 4, "Cn": 5,
]

// MARK: - Documented default blocks (LineBreak.txt / EastAsianWidth.txt headers)
//
// These are stated in prose in the file headers, not as machine-readable
// `@missing:` lines, so we replicate them explicitly. They apply to the
// *unassigned* code points in the ranges; assigned code points overwrite them
// via the explicit assignments layered on top.

let lineBreakDefaultID: [ClosedRange<UInt32>] = [
    0x3400...0x4DBF, 0x4E00...0x9FFF, 0xF900...0xFAFF,
    0x20000...0x2FFFD, 0x30000...0x3FFFD,
    0x1F000...0x1FAFF, 0x1FC00...0x1FFFD,
]
let lineBreakDefaultPR: [ClosedRange<UInt32>] = [0x20A0...0x20CF]

let eastAsianWidthDefaultW: [ClosedRange<UInt32>] = [
    0x3400...0x4DBF, 0x4E00...0x9FFF, 0xF900...0xFAFF,
    0x20000...0x2FFFD, 0x30000...0x3FFFD,
]

// MARK: - UCD parsing

let maxScalar: UInt32 = 0x10FFFF

/// Parses one UCD data line into `(range, value-field)`, or `nil` for blank /
/// comment / `@missing` lines. Handles both `A..B;V` and `A..B ; V` spacing.
func parseUCDLine(_ line: String) -> (ClosedRange<UInt32>, String)? {
    let beforeComment = line.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false)[0]
    let trimmed = beforeComment.trimmingCharacters(in: .whitespaces)
    guard !trimmed.isEmpty else { return nil }

    let fields = trimmed.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }
    guard fields.count >= 2 else { return nil }

    let bounds = fields[0].components(separatedBy: "..")
    guard let lo = UInt32(bounds[0], radix: 16) else { return nil }
    let hi = bounds.count > 1 ? (UInt32(bounds[1], radix: 16) ?? lo) : lo
    guard lo <= hi, hi <= maxScalar else { return nil }
    return (lo...hi, fields[1])
}

/// Reads a UCD file and returns the `(range, rawValue)` assignments produced by
/// mapping each value field through `map` (fields that map to `nil` are skipped
/// — e.g. non-`Extended_Pictographic` lines in emoji-data.txt).
func readAssignments(_ path: String, map: (String) -> UInt8?) -> [(ClosedRange<UInt32>, UInt8)] {
    guard let contents = try? String(contentsOfFile: path, encoding: .utf8) else {
        fatalError("Cannot read \(path)")
    }
    var result: [(ClosedRange<UInt32>, UInt8)] = []
    for line in contents.split(separator: "\n", omittingEmptySubsequences: false) {
        guard let (range, valueField) = parseUCDLine(String(line)) else { continue }
        guard let raw = map(valueField) else { continue }
        result.append((range, raw))
    }
    return result
}

// MARK: - Table building & serialization

/// Builds the run-length-encoded table for one property. Layers, in order:
/// global default -> documented block defaults -> explicit assignments.
///
/// `blockDefaultExclusions` are code points the documented block defaults must
/// NOT touch. For Line_Break this is the Extended_Pictographic set: UAX #14
/// overrides LineBreak.txt's prose "default to ID" for unassigned pictographic
/// code points, keeping them XX so reserved emoji slots break as AL rather than
/// as ideographs. (Assigned code points are unaffected either way — the explicit
/// assignment layer overwrites the block default.)
func buildTable(
    defaultValue: UInt8,
    blockDefaults: [(ranges: [ClosedRange<UInt32>], value: UInt8)],
    assignments: [(ClosedRange<UInt32>, UInt8)],
    blockDefaultExclusions: Set<UInt32> = []
) -> [(start: UInt32, value: UInt8)] {
    var flat = [UInt8](repeating: defaultValue, count: Int(maxScalar) + 1)
    for layer in blockDefaults {
        for range in layer.ranges {
            for cp in range where !blockDefaultExclusions.contains(cp) {
                flat[Int(cp)] = layer.value
            }
        }
    }
    for (range, value) in assignments {
        for cp in range { flat[Int(cp)] = value }
    }

    var runs: [(start: UInt32, value: UInt8)] = []
    var previous: UInt8? = nil
    for cp in 0...maxScalar {
        let value = flat[Int(cp)]
        if value != previous {
            runs.append((cp, value))
            previous = value
        }
    }
    return runs
}

/// Packs runs as little-endian `UInt32` = `(start << 8) | value`, base64-encoded.
func serialize(_ runs: [(start: UInt32, value: UInt8)]) -> String {
    var bytes = [UInt8]()
    bytes.reserveCapacity(runs.count * 4)
    for run in runs {
        let packed = (run.start << 8) | UInt32(run.value)
        bytes.append(UInt8(packed & 0xFF))
        bytes.append(UInt8((packed >> 8) & 0xFF))
        bytes.append(UInt8((packed >> 16) & 0xFF))
        bytes.append(UInt8((packed >> 24) & 0xFF))
    }
    return Data(bytes).base64EncodedString()
}

// MARK: - Main

let arguments = CommandLine.arguments
let inputDir = arguments.count > 1 ? arguments[1] : "UnicodeData/17.0.0"
let outputPath = arguments.count > 2 ? arguments[2] : "Sources/Mangos2d/Misc/UnicodeTables.generated.swift"
let version = arguments.count > 3 ? arguments[3] : "17.0.0"

func input(_ name: String) -> String { "\(inputDir)/\(name)" }

let lineBreakAssignments = readAssignments(input("LineBreak.txt")) { lineBreakValues[$0] }
let eastAsianWidthAssignments = readAssignments(input("EastAsianWidth.txt")) { eastAsianWidthValues[$0] }
let generalCategoryAssignments = readAssignments(input("DerivedGeneralCategory.txt")) {
    generalCategoryValues[$0] ?? 0
}
let extendedPictographicAssignments = readAssignments(input("emoji-data.txt")) {
    $0 == "Extended_Pictographic" ? 1 : nil
}

// Extended_Pictographic code points are excluded from Line_Break's ID/PR block
// defaults (see `buildTable`).
var extendedPictographicScalars = Set<UInt32>()
for (range, _) in extendedPictographicAssignments {
    for cp in range { extendedPictographicScalars.insert(cp) }
}

let lineBreakTable = buildTable(
    defaultValue: lineBreakValues["XX"]!,
    blockDefaults: [
        (lineBreakDefaultID, lineBreakValues["ID"]!),
        (lineBreakDefaultPR, lineBreakValues["PR"]!),
    ],
    assignments: lineBreakAssignments,
    blockDefaultExclusions: extendedPictographicScalars
)
let eastAsianWidthTable = buildTable(
    defaultValue: eastAsianWidthValues["N"]!,
    blockDefaults: [(eastAsianWidthDefaultW, eastAsianWidthValues["W"]!)],
    assignments: eastAsianWidthAssignments
)
let generalCategoryTable = buildTable(
    defaultValue: generalCategoryValues["Cn"]!,
    blockDefaults: [],
    assignments: generalCategoryAssignments
)
let extendedPictographicTable = buildTable(
    defaultValue: 0,
    blockDefaults: [],
    assignments: extendedPictographicAssignments
)

let output = """
// GENERATED FILE — DO NOT EDIT.
//
// Pinned Unicode property tables for `LineBreaker`, derived from the vendored
// Unicode \(version) UCD files in `UnicodeData/\(version)/`.
//
// Regenerate with:  swift run UnicodeTableGenerator
//
// Each table is a run-length-encoded, base64-packed array of little-endian
// UInt32 values `(startScalar << 8) | rawValue`, decoded and searched by
// `UnicodeTables` in `UnicodeTables.swift`.

extension UnicodeTables {
    static let unicodeVersion = "\(version)"

    static let lineBreakTableBase64 = "\(serialize(lineBreakTable))"

    static let eastAsianWidthTableBase64 = "\(serialize(eastAsianWidthTable))"

    static let generalCategoryTableBase64 = "\(serialize(generalCategoryTable))"

    static let extendedPictographicTableBase64 = "\(serialize(extendedPictographicTable))"
}

"""

do {
    try output.write(toFile: outputPath, atomically: true, encoding: .utf8)
} catch {
    fatalError("Cannot write \(outputPath): \(error)")
}

print("Wrote \(outputPath) (Unicode \(version))")
print("  Line_Break:            \(lineBreakTable.count) runs")
print("  East_Asian_Width:      \(eastAsianWidthTable.count) runs")
print("  General_Category:      \(generalCategoryTable.count) runs")
print("  Extended_Pictographic: \(extendedPictographicTable.count) runs")
