import Foundation
import Testing
@testable import SpriteSheetPacker

/// Each test packs images in its own temporary folder.
final class PackingTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: "PackingTests-\(UUID())")
    private var input: URL { folder.appending(path: "Game") }
    private var messages: [String] = []

    init() throws {
        try FileManager.default.createDirectory(at: input, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: folder)
    }

    /// Adds an image of one colour. Two images of the same size and shade are identical.
    private func addImage(_ name: String, width: Int, height: Int, shade: UInt8 = 50) throws {
        let pixel = Image.Pixel(red: 200, green: 100, blue: shade, alpha: 255)
        try addImage(name, Image(
            size: PixelSize(width: width, height: height),
            pixels: Array(repeating: pixel, count: width * height)
        ))
    }

    private func addImage(_ name: String, _ image: Image) throws {
        let url = input.appending(path: name)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try image.writePNG(to: url)
    }

    private func pack(
        scales: [Int] = [1],
        format: SheetFormat = .png,
        maxSize: Int = 4096,
        output: URL? = nil
    ) throws {
        var options = Options(input: input, output: output)
        options.scales = scales
        options.format = format
        options.maxSize = maxSize
        try packSprites(options) { messages.append($0) }
    }

    private func sheet(_ name: String) throws -> SpriteSheetFile {
        return try JSONDecoder().decode(SpriteSheetFile.self, from: Data(contentsOf: folder.appending(path: name)))
    }

    private func outputFiles() throws -> [String] {
        return try FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))
            .filter { $0.contains(".") }.sorted()
    }

    @Test
    func namesFramesAfterTheirPath() throws {
        try addImage("Player.png", width: 8, height: 8)
        try addImage("Buttons/Play.png", width: 8, height: 8)
        try Data().write(to: input.appending(path: ".hidden"))
        try Data().write(to: input.appending(path: "notes.txt"))

        try pack()

        #expect(try sheet("Game.json").frames.keys.sorted() == ["Buttons/Play", "Player"])
        #expect(messages.contains("Ignored notes.txt, which isn't a supported image"))
        #expect(!messages.contains { $0.contains(".hidden") })
    }

    @Test
    func writesOneSheetForEachScale() throws {
        try addImage("Player.png", width: 30, height: 15)

        try pack(scales: [1, 2, 3])

        #expect(try outputFiles() == [
            "Game.json", "Game.png", "Game@2x.json", "Game@2x.png", "Game@3x.json", "Game@3x.png",
        ])
        #expect(try sheet("Game.json").frames["Player"]?.sourceSize == SpriteSheetFile.Size(w: 10, h: 5))
        #expect(try sheet("Game@2x.json").frames["Player"]?.sourceSize == SpriteSheetFile.Size(w: 20, h: 10))
        #expect(try sheet("Game@3x.json").frames["Player"]?.sourceSize == SpriteSheetFile.Size(w: 30, h: 15))
        #expect(try sheet("Game@3x.json").meta.image == "Game@3x.png")
        #expect(try sheet("Game@3x.json").meta.scale == "3")
    }

    @Test
    func writesTheSameFilesWhenPackingAgain() throws {
        for index in 1...12 {
            try addImage("Sprite\(index).png", width: 10 + index % 4, height: 20 - index % 3)
        }

        try pack()
        let files = try ["Game.json", "Game.png"].map { try Data(contentsOf: folder.appending(path: $0)) }
        try pack()

        #expect(try ["Game.json", "Game.png"].map { try Data(contentsOf: folder.appending(path: $0)) } == files)
    }

    @Test
    func splitsIntoSeveralSheetsAndRemovesThoseThatAreNoLongerNeeded() throws {
        for index in 1...3 {
            try addImage("Sprite\(index).png", width: 60, height: 60, shade: UInt8(index))
        }
        // Not listed by the first sheet, so it isn't ours to delete.
        let unrelated = folder.appending(path: "Game-3@2x.json")
        try Data("{}".utf8).write(to: unrelated)

        try pack(scales: [2], maxSize: 64)

        #expect(try sheet("Game@2x.json").meta.relatedMultiPacks == ["Game-1@2x.json", "Game-2@2x.json"])
        #expect(try sheet("Game-1@2x.json").meta.relatedMultiPacks == nil)
        #expect(try sheet("Game-1@2x.json").meta.image == "Game-1@2x.png")

        try pack(scales: [2])

        #expect(try outputFiles() == ["Game-3@2x.json", "Game@2x.json", "Game@2x.png"])
        #expect(try sheet("Game@2x.json").frames.count == 3)
        #expect(try sheet("Game@2x.json").meta.relatedMultiPacks == nil)
    }

    @Test
    func writesPNGSheetsWith256Colors() throws {
        try addImage("Player.png", Image.gradient(size: PixelSize(width: 60, height: 60)))

        try pack()
        let original = try Image(contentsOf: folder.appending(path: "Game.png"))
        try pack(format: .png8)

        #expect(try outputFiles() == ["Game.json", "Game.png"])
        #expect(try sheet("Game.json").meta.image == "Game.png")
        let image = try Image(contentsOf: folder.appending(path: "Game.png"))
        #expect(image.size == original.size)
        #expect(Set(original.pixels).count > 256)
        #expect(Set(image.pixels).count <= 256)
    }

    @Test(.enabled(if: isWebPInstalled, "Needs the cwebp command"))
    func writesWebPSheets() throws {
        try addImage("Player.png", width: 40, height: 30)
        try addImage("Enemy.png", width: 20, height: 50, shade: 200)

        try pack()
        let original = try Image(contentsOf: folder.appending(path: "Game.png"))
        try pack(format: .webp)

        // The PNG file isn't used anymore.
        #expect(try outputFiles() == ["Game.json", "Game.webp"])
        #expect(try sheet("Game.json").meta.image == "Game.webp")
        #expect(messages.contains { $0.hasPrefix("Game.webp: 2 sprites") })

        let image = try Image(contentsOf: folder.appending(path: "Game.webp"))
        #expect(image.size == original.size)
        #expect(image.pixels.map(\.alpha) == original.pixels.map(\.alpha))
        // The colours change a little, mostly at the edges.
        let differences = zip(image.pixels, original.pixels).filter { $1.alpha > 0 }.map { pixel, expected in
            max(
                abs(Int(pixel.red) - Int(expected.red)),
                abs(Int(pixel.green) - Int(expected.green)),
                abs(Int(pixel.blue) - Int(expected.blue))
            )
        }
        #expect(differences.reduce(0, +) <= differences.count * 5)
    }

    @Test(.enabled(if: isWebPInstalled, "Needs the cwebp command"))
    func removesEverySheetInTheOtherFormat() throws {
        for index in 1...3 {
            try addImage("Sprite\(index).png", width: 60, height: 60, shade: UInt8(index))
        }

        try pack(format: .webp, maxSize: 64)
        #expect(try outputFiles() == [
            "Game-1.json", "Game-1.webp", "Game-2.json", "Game-2.webp", "Game.json", "Game.webp",
        ])

        try pack(maxSize: 130)
        #expect(try outputFiles() == ["Game.json", "Game.png"])
    }

    @Test
    func throwsWhenTheWebPCommandIsMissing() {
        let error = #expect(throws: PackError.self) { try WebPEncoder(searchPath: folder.path(percentEncoded: false)) }
        #expect(error?.description.contains("brew install webp") == true)
    }

    @Test
    func storesIdenticalSpritesOnce() throws {
        // The same 24x12 pixels, with and without a transparent border.
        try addImage("Play.png", width: 24, height: 12)
        var bordered = Image(size: PixelSize(width: 36, height: 24))
        for y in 6..<18 {
            for x in 12..<36 {
                bordered[x, y] = Image.Pixel(red: 200, green: 100, blue: 50, alpha: 255)
            }
        }
        try addImage("Start.png", bordered)
        try addImage("Other.png", width: 24, height: 12, shade: 100)

        try pack(scales: [1, 2])

        let frames = try sheet("Game@2x.json").frames
        let play = try #require(frames["Play"])
        let start = try #require(frames["Start"])
        #expect(start.frame == play.frame)
        #expect(start.rotated == play.rotated)
        #expect(frames["Other"]?.frame != play.frame)

        #expect(!play.trimmed)
        #expect(play.spriteSourceSize == SpriteSheetFile.Rect(x: 0, y: 0, w: 24, h: 12))
        #expect(play.sourceSize == SpriteSheetFile.Size(w: 24, h: 12))
        #expect(start.trimmed)
        #expect(start.spriteSourceSize == SpriteSheetFile.Rect(x: 12, y: 6, w: 24, h: 12))
        #expect(start.sourceSize == SpriteSheetFile.Size(w: 36, h: 24))

        let small = try sheet("Game.json").frames
        #expect(small["Start"]?.frame == small["Play"]?.frame)

        // Once, and not for each scale.
        #expect(messages.filter { $0.hasPrefix("Warning") } == [
            "Warning: these sprites are identical, so they share one place in the sheet: \"Play\", \"Start\"",
        ])
        #expect(messages.contains { $0.hasPrefix("Game@2x.png: 3 sprites") })
    }

    @Test
    func throwsWhenAPartWouldReplaceTheSheetOfAnotherFolder() throws {
        try FileManager.default.createDirectory(at: folder.appending(path: "Game-1"), withIntermediateDirectories: true)
        try addImage("A.png", width: 60, height: 60)
        try addImage("B.png", width: 60, height: 60, shade: 100)

        #expect(throws: PackError.self) { try pack(maxSize: 64) }
        #expect(try outputFiles().isEmpty)
    }

    @Test
    func throwsWhenAnImageIsTooLarge() throws {
        try addImage("Sky.png", width: 63, height: 10)

        let error = #expect(throws: PackError.self) { try pack(maxSize: 64) }
        #expect(error?.description.contains("Sky is too large") == true)
    }

    @Test
    func throwsWhenTwoImagesHaveTheSameName() throws {
        try addImage("Player.png", width: 8, height: 8)
        try FileManager.default.copyItem(
            at: input.appending(path: "Player.png"),
            to: input.appending(path: "Player.bmp")
        )

        #expect(throws: PackError("Player.bmp and Player.png would both be named \"Player\"")) { try pack() }
    }

    @Test
    func throwsWithoutImages() {
        #expect(throws: PackError.self) { try pack() }
    }

    @Test
    func throwsWhenTheFolderIsMissing() throws {
        try FileManager.default.removeItem(at: input)

        #expect(throws: PackError.self) { try pack() }
    }

    @Test
    func refusesToWriteInsideTheFolderOfImages() throws {
        try addImage("Player.png", width: 8, height: 8)

        #expect(throws: PackError.self) { try pack(output: input) }
        #expect(throws: PackError.self) { try pack(output: input.appending(path: "Sheets")) }
    }
}

private let isWebPInstalled = (try? WebPEncoder()) != nil
