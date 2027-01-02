/// Where sprites go in a sheet.
struct SheetLayout: Equatable {
    struct Placement: Equatable {
        /// The index of the sprite in the list that was packed.
        var sprite: Int
        /// The place in the sheet. Its width and height are swapped if the sprite is rotated.
        var rect: PixelRect
        /// Whether the sprite is rotated by 90 degrees.
        var rotated: Bool
    }

    var size: PixelSize
    var placements: [Placement]
}

extension SheetLayout {
    /// Packs sprites in as few and as small sheets as it can find.
    /// - Parameters:
    ///   - sizes: The sizes of the sprites. Each must fit in a sheet.
    ///   - gap: The space to leave between two sprites.
    ///   - maxSize: The maximum width and height of a sheet.
    static func sheets(for sizes: [PixelSize], gap: Int, maxSize: Int) -> [SheetLayout] {
        precondition(sizes.allSatisfy { max($0.width, $0.height) <= maxSize }, "A sprite is larger than a sheet")

        var sheets: [SheetLayout] = []
        var remaining = Array(sizes.indices)
        while !remaining.isEmpty {
            if let sheet = smallest(for: remaining, sizes: sizes, gap: gap, maxSize: maxSize) {
                sheets.append(sheet)
                break
            }
            // They don't fit in one sheet: fill it as much as possible, and continue with the others.
            let full = fullest(for: remaining, sizes: sizes, gap: gap, maxSize: maxSize)
            let used = Set(full.placements.map(\.sprite))
            let sprites = remaining.filter(used.contains)
            sheets.append(smallest(for: sprites, sizes: sizes, gap: gap, maxSize: maxSize) ?? full)
            remaining.removeAll(where: used.contains)
        }
        return sheets
    }

    /// Returns the smallest sheet found that contains all the sprites, or nil if none does.
    private static func smallest(for sprites: [Int], sizes: [PixelSize], gap: Int, maxSize: Int) -> SheetLayout? {
        let cells = sprites.map { sizes[$0].adding(gap) }
        let maxCellSize = maxSize + gap
        let area = cells.reduce(0) { $0 + $1.area }
        // No sheet can be narrower than its largest sprite, or than what its maximum height imposes.
        let minWidth = max(cells.map { min($0.width, $0.height) }.max() ?? 0, area.dividedRoundingUp(by: maxCellSize))
        guard minWidth <= maxCellSize else { return nil }
        let maxWidth = max(minWidth, min(maxCellSize, cells.reduce(0) { $0 + max($1.width, $1.height) }))

        let attempts = 64
        let widths = Set((0...attempts).map { minWidth + (maxWidth - minWidth) * $0 / attempts }).sorted()
        var best: SheetLayout?

        for order in orders(of: sprites, sizes: sizes) {
            for width in widths {
                for rule in MaxRects.Rule.allCases {
                    let bin = PixelSize(width: width, height: maxCellSize)
                    let maxArea = best?.size.area ?? .max
                    let sheet = SheetLayout(
                        placing: order, sizes: sizes, gap: gap, in: bin, rule: rule, maxArea: maxArea
                    )
                    guard sheet.placements.count == sprites.count else { continue }
                    if best.map({ sheet.size.isBetter(than: $0.size) }) ?? true {
                        best = sheet
                    }
                }
            }
        }
        return best
    }

    /// Returns the sheet of the maximum size that the sprites fill the most.
    private static func fullest(for sprites: [Int], sizes: [PixelSize], gap: Int, maxSize: Int) -> SheetLayout {
        let bin = PixelSize(width: maxSize, height: maxSize).adding(gap)
        var best: (sheet: SheetLayout, area: Int)?

        for order in orders(of: sprites, sizes: sizes) {
            for rule in MaxRects.Rule.allCases {
                let sheet = SheetLayout(placing: order, sizes: sizes, gap: gap, in: bin, rule: rule)
                let area = sheet.placements.reduce(0) { $0 + sizes[$1.sprite].area }
                if area > best?.area ?? -1 {
                    best = (sheet, area)
                }
            }
        }
        return best!.sheet
    }

    /// The orders in which to try placing the sprites. Large ones go first, as small ones fit between them.
    ///
    /// The sorted orders are followed by variations of them, with a few sprites swapped at random. One of these
    /// often saves some space, or even a sheet.
    private static func orders(of sprites: [Int], sizes: [PixelSize]) -> [[Int]] {
        let keys: [(PixelSize) -> (Int, Int)] = [
            { ($0.area, max($0.width, $0.height)) },
            { (max($0.width, $0.height), min($0.width, $0.height)) },
            { (min($0.width, $0.height), max($0.width, $0.height)) },
        ]
        let sortedOrders = keys.map { key in
            sprites.sorted { first, second in
                let (firstKey, secondKey) = (key(sizes[first]), key(sizes[second]))
                // Sprites of the same size keep their order, so that packing twice gives the same sheet.
                return firstKey == secondKey ? first < second : firstKey > secondKey
            }
        }

        // Each order takes much longer with many sprites, so try fewer then: 50 up to 63 sprites, 20 for 100, and
        // none from 448.
        let variationCount = min(50, 200_000 / (sprites.count * sprites.count))
        // Always the same random numbers, so that packing twice gives the same sheet.
        var random = SeededGenerator(state: 1)
        let variations = (0..<variationCount).map { index in
            var order = sortedOrders[index % sortedOrders.count]
            for _ in 0...(index % 6) {
                order.swapAt(
                    .random(in: order.indices, using: &random),
                    .random(in: order.indices, using: &random)
                )
            }
            return order
        }
        return sortedOrders + variations
    }

    /// Places the sprites that fit, each with a gap on its right and bottom.
    /// - Parameter maxArea: If given, the sheet is only useful if it contains every sprite and isn't larger than
    ///   this. To save time, it stops before placing them all when that isn't possible.
    private init(
        placing sprites: [Int],
        sizes: [PixelSize],
        gap: Int,
        in bin: PixelSize,
        rule: MaxRects.Rule,
        maxArea: Int? = nil
    ) {
        var packer = MaxRects(size: bin, rule: rule)
        size = PixelSize(width: 0, height: 0)
        placements = []

        for sprite in sprites {
            guard let place = packer.insert(sizes[sprite].adding(gap)) else {
                if maxArea != nil { return }
                continue
            }
            var rect = place.rect
            rect.width -= gap
            rect.height -= gap
            size.width = max(size.width, rect.maxX)
            size.height = max(size.height, rect.maxY)
            if let maxArea, size.area > maxArea { return }
            placements.append(Placement(sprite: sprite, rect: rect, rotated: place.rotated))
        }
    }
}

private extension PixelSize {
    func adding(_ gap: Int) -> PixelSize {
        return PixelSize(width: width + gap, height: height + gap)
    }

    /// Smaller is better, then closer to a square.
    func isBetter(than other: PixelSize) -> Bool {
        return (area, max(width, height)) < (other.area, max(other.width, other.height))
    }
}

private extension Int {
    func dividedRoundingUp(by divisor: Int) -> Int {
        return (self + divisor - 1) / divisor
    }
}

/// Random numbers that are always the same for a given start (the SplitMix64 algorithm).
struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}
