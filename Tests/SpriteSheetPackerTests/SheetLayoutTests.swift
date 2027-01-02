import Testing
@testable import SpriteSheetPacker

struct SheetLayoutTests {
    @Test(arguments: 1...20 as ClosedRange<UInt64>)
    func placesEverySpriteOnceWithoutOverlap(seed: UInt64) {
        var random = SeededGenerator(state: seed)
        let sizes = (0..<40).map { _ in
            PixelSize(width: .random(in: 1...120, using: &random), height: .random(in: 1...120, using: &random))
        }

        // The sprites have about 146,000 pixels, so they need several sheets.
        let sheets = SheetLayout.sheets(for: sizes, gap: 2, maxSize: 200)

        #expect(sheets.count > 1)
        #expect(sheets.flatMap { $0.placements.map(\.sprite) }.sorted() == Array(sizes.indices))
        for sheet in sheets {
            #expect(sheet.size.width <= 200 && sheet.size.height <= 200)
            let bounds = PixelRect(x: 0, y: 0, width: sheet.size.width, height: sheet.size.height)
            for (index, placement) in sheet.placements.enumerated() {
                let size = sizes[placement.sprite]
                let expectedSize = placement.rotated ? size.rotated : size
                #expect(PixelSize(width: placement.rect.width, height: placement.rect.height) == expectedSize)
                #expect(bounds.contains(placement.rect))

                var rectWithGap = placement.rect
                rectWithGap.width += 2
                rectWithGap.height += 2
                for other in sheet.placements[(index + 1)...] {
                    var otherWithGap = other.rect
                    otherWithGap.width += 2
                    otherWithGap.height += 2
                    #expect(!rectWithGap.intersects(otherWithGap))
                }
            }
        }
    }

    @Test
    func fillsASheetExactly() {
        let sizes = Array(repeating: PixelSize(width: 10, height: 10), count: 16)

        let sheets = SheetLayout.sheets(for: sizes, gap: 0, maxSize: 40)

        #expect(sheets.map(\.size) == [PixelSize(width: 40, height: 40)])
    }

    @Test
    func acceptsASpriteAsLargeAsTheSheet() {
        let sheets = SheetLayout.sheets(for: [PixelSize(width: 64, height: 64)], gap: 2, maxSize: 64)

        #expect(sheets.map(\.size) == [PixelSize(width: 64, height: 64)])
    }

    @Test
    func rotatesASpriteToSaveSpace() {
        let sizes = [PixelSize(width: 100, height: 10), PixelSize(width: 10, height: 100)]

        let sheets = SheetLayout.sheets(for: sizes, gap: 0, maxSize: 200)

        #expect(sheets.map(\.size.area) == [2000])
        #expect(sheets[0].placements.filter(\.rotated).count == 1)
    }

    @Test
    func packsReasonablyTightly() {
        var random = SeededGenerator(state: 7)
        let sizes = (0..<50).map { _ in
            PixelSize(width: .random(in: 20...100, using: &random), height: .random(in: 20...100, using: &random))
        }

        let sheets = SheetLayout.sheets(for: sizes, gap: 0, maxSize: 4096)

        #expect(sheets.count == 1)
        let used = Double(sizes.reduce(0) { $0 + $1.area }) / Double(sheets[0].size.area)
        #expect(used > 0.9)
    }

    @Test
    func packsTheSameWayTwice() {
        var random = SeededGenerator(state: 3)
        let sizes = (0..<40).map { _ in
            PixelSize(width: .random(in: 1...120, using: &random), height: .random(in: 1...120, using: &random))
        }

        let first = SheetLayout.sheets(for: sizes, gap: 2, maxSize: 300)
        let second = SheetLayout.sheets(for: sizes, gap: 2, maxSize: 300)

        #expect(first == second)
    }

    /// The sizes of GraviMaze's `Menu-Large@3x`, which the sorted orders alone can't place in one sheet.
    @Test
    func triesVariationsToSaveASheet() {
        let sizes = [
            (1133, 1284), (1282, 676), (1282, 1860), (722, 1218), (282, 1432), (282, 1750),
            (1282, 1920), (1282, 1000), (1282, 2098), (1282, 638), (1166, 1493),
        ].map { PixelSize(width: $0.0, height: $0.1) }

        #expect(SheetLayout.sheets(for: sizes, gap: 2, maxSize: 4096).count == 1)
    }
}
