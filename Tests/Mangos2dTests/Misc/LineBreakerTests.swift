import Testing
import Foundation
@testable import Mangos2d

struct LineBreakerTests {
    @Test("Unicode Line Breaking Algorithm - All test cases")
    func allLineBreakTests() throws {
        // Load test data from project resources
        let testFileURL = Bundle.module.url(forResource: "Assets/LineBreakTest", withExtension: "txt")!
        let testFileContents = try String(contentsOf: testFileURL, encoding: .utf8)

        for (index, line) in testFileContents.split(separator: "\n").enumerated() {
            let lineNumber = index + 1
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // Skip empty lines and comments
            guard !trimmed.isEmpty, !trimmed.hasPrefix("#") else { continue }

            // Remove inline comments
            let parts = trimmed.split(separator: "#", maxSplits: 1)
            guard let dataPart = parts.first else { continue }

            // Parse the test line: symbol codepoint symbol codepoint ... symbol
            var breakBehaviours: [BreakBehavior] = []
            var scalars: [Unicode.Scalar] = []
            dataPart
                .split(separator: " ")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .forEach { token in
                    switch token {
                    case "×", "÷":
                        breakBehaviours.append(BreakBehavior(rawValue: token)!)
                    default:
                        let codePoint = UInt32(token, radix: 16)!
                        scalars.append(Unicode.Scalar(codePoint)!)
                    }
                }

            // Valid test case must have n scalars and n+1 break symbols
            guard breakBehaviours.count == scalars.count + 1 else { continue }

            if lineNumber == 16661 {
                // Place breakpoint for debugging.
            }

            let result = LineBreaker().findBreakBehaviors(for: scalars)
                // The unit test file treats mandatory as opportunity.
                .map { $0 == .mandatory ? .opportunity : $0 }

            try #require(result == breakBehaviours, "Failure line \(lineNumber): \(trimmed)")
        }
    }

    @Test("Pinned Unicode version matches the conformance fixture")
    func pinnedVersionMatchesFixture() throws {
        // The generated property tables and this fixture must come from the same
        // Unicode release. If they drift (fixture bumped without regenerating the
        // tables, or vice versa), the conformance test above is no longer
        // meaningful — so assert the versions agree.
        let testFileURL = Bundle.module.url(forResource: "Assets/LineBreakTest", withExtension: "txt")!
        let firstLine = try String(contentsOf: testFileURL, encoding: .utf8)
            .split(separator: "\n", maxSplits: 1).first.map(String.init) ?? ""
        #expect(
            firstLine.contains(UnicodeTables.unicodeVersion),
            "Fixture header (\(firstLine)) does not match pinned Unicode \(UnicodeTables.unicodeVersion); regenerate the tables and fixture together."
        )
    }
}
