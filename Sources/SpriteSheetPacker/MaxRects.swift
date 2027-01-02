struct PixelSize: Hashable {
    var width: Int
    var height: Int

    var area: Int { width * height }
    var rotated: PixelSize { PixelSize(width: height, height: width) }
}

struct PixelRect: Equatable {
    var x: Int
    var y: Int
    var width: Int
    var height: Int

    var maxX: Int { x + width }
    var maxY: Int { y + height }

    func contains(_ other: PixelRect) -> Bool {
        return other.x >= x && other.y >= y && other.maxX <= maxX && other.maxY <= maxY
    }

    func intersects(_ other: PixelRect) -> Bool {
        return other.x < maxX && other.maxX > x && other.y < maxY && other.maxY > y
    }
}

/// Places rectangles in a larger one, with the MaxRects algorithm.
///
/// It keeps the list of the largest free rectangles, which can overlap. See "A Thousand Ways to Pack the
/// Bin" by Jukka Jylänki, and the author's public domain code: https://github.com/juj/RectangleBinPack
struct MaxRects {
    /// How to choose between the places where a rectangle fits.
    enum Rule: CaseIterable {
        /// Where it leaves the least space on its tightest side.
        case bestShortSide
        /// Where it goes the least far down, then the least far right.
        case topLeft
    }

    private let rule: Rule
    private var freeRects: [PixelRect]

    init(size: PixelSize, rule: Rule) {
        self.rule = rule
        freeRects = [PixelRect(x: 0, y: 0, width: size.width, height: size.height)]
    }

    /// Places a rectangle, rotated by 90 degrees if it fits better that way.
    /// - Returns: The place, or nil if there isn't enough space left.
    mutating func insert(_ size: PixelSize) -> (rect: PixelRect, rotated: Bool)? {
        var best: (rect: PixelRect, rotated: Bool)?
        var bestScore = (Int.max, Int.max)

        for rotated in size.width == size.height ? [false] : [false, true] {
            let size = rotated ? size.rotated : size
            for free in freeRects where free.width >= size.width && free.height >= size.height {
                let score = score(of: size, in: free)
                if score < bestScore {
                    bestScore = score
                    best = (PixelRect(x: free.x, y: free.y, width: size.width, height: size.height), rotated)
                }
            }
        }

        if let best {
            remove(best.rect)
        }
        return best
    }

    /// The lowest score wins.
    private func score(of size: PixelSize, in free: PixelRect) -> (Int, Int) {
        switch rule {
        case .bestShortSide:
            let horizontal = free.width - size.width
            let vertical = free.height - size.height
            return (min(horizontal, vertical), max(horizontal, vertical))
        case .topLeft:
            return (free.y + size.height, free.x)
        }
    }

    /// Removes a used rectangle from the free ones.
    private mutating func remove(_ used: PixelRect) {
        var untouched: [PixelRect] = []
        var pieces: [PixelRect] = []

        for free in freeRects {
            guard free.intersects(used) else {
                untouched.append(free)
                continue
            }
            if used.y > free.y {
                pieces.append(PixelRect(x: free.x, y: free.y, width: free.width, height: used.y - free.y))
            }
            if used.maxY < free.maxY {
                pieces.append(PixelRect(x: free.x, y: used.maxY, width: free.width, height: free.maxY - used.maxY))
            }
            if used.x > free.x {
                pieces.append(PixelRect(x: free.x, y: free.y, width: used.x - free.x, height: free.height))
            }
            if used.maxX < free.maxX {
                pieces.append(PixelRect(x: used.maxX, y: free.y, width: free.maxX - used.maxX, height: free.height))
            }
        }

        // Only keep the largest free rectangles. An untouched one can't be inside a piece, as the piece comes
        // from another free rectangle, which would have contained it.
        freeRects = untouched
        for (index, piece) in pieces.enumerated() {
            let isInsideAnother = untouched.contains { $0.contains(piece) }
                || pieces.enumerated().contains { otherIndex, other in
                    // Of two equal pieces, keep the first.
                    otherIndex != index && other.contains(piece) && (other != piece || otherIndex < index)
                }
            if !isInsideAnother {
                freeRects.append(piece)
            }
        }
    }
}
