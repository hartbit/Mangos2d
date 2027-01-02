import Foundation
import Testing
@testable import SpriteSheetPacker

struct OptionsTests {
    @Test
    func usesDefaults() throws {
        let options = try #require(try Options(arguments: ["/art/Game"]))

        #expect(options.input.lastPathComponent == "Game")
        #expect(options.output.path(percentEncoded: false) == "/art/")
        #expect(options.scales == [1])
        #expect(options.format == .png)
        #expect(options.maxSize == 4096)
    }

    @Test
    func readsEveryOption() throws {
        let arguments = [
            "--scales", "3,2", "/art/Game/", "--output", "/sheets", "--max-size", "2048", "--format", "webp",
        ]
        let options = try #require(try Options(arguments: arguments))

        #expect(options.input.lastPathComponent == "Game")
        #expect(options.output.lastPathComponent == "sheets")
        #expect(options.scales == [2, 3])
        #expect(options.format == .webp)
        #expect(options.maxSize == 2048)
    }

    @Test(arguments: SheetFormat.allCases)
    func readsEveryFormat(_ format: SheetFormat) throws {
        #expect(try Options(arguments: ["Game", "--format", "\(format)"])?.format == format)
    }

    @Test
    func returnsNilForHelp() throws {
        #expect(try Options(arguments: ["--help"]) == nil)
    }

    @Test(arguments: [
        [],
        ["Game", "Menu"],
        ["Game", "--trim"],
        ["Game", "--scales"],
        ["Game", "--scales", "0"],
        ["Game", "--scales", "2,"],
        ["Game", "--scales", "1.5"],
        ["Game", "--max-size", "0"],
        ["Game", "--max-size", "big"],
        ["Game", "--max-size", "16385"],
        ["Game", "--max-size", "16384", "--format", "webp"],
        ["Game", "--format"],
        ["Game", "--format", "jpg"],
    ])
    func rejectsInvalidArguments(_ arguments: [String]) {
        #expect(throws: PackError.self) { try Options(arguments: arguments) }
    }
}
