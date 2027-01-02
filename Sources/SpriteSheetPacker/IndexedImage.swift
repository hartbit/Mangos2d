import Foundation

/// An image with at most 256 different colours. Each pixel takes one byte: the index of its colour in a palette.
struct IndexedImage {
    static let maxColors = 256

    let size: PixelSize
    private(set) var palette: [Image.Pixel]
    /// For each pixel, row by row from the top, the index of its colour in `palette`.
    private(set) var indices: [UInt8]

    /// Reduces the colours of an image. An image that has few enough colours doesn't change.
    ///
    /// Opaque pixels stay opaque, and transparent pixels stay transparent.
    init(_ image: Image) {
        size = image.size
        if let palette = Self.exactPalette(of: image) {
            self.palette = palette
            let indexes = Dictionary(uniqueKeysWithValues: palette.enumerated().map { ($1, UInt8($0)) })
            indices = image.pixels.map { indexes[$0.normalized]! }
        } else {
            let hasTransparency = image.pixels.contains { $0.alpha == 0 }
            let colors = ColorGroups(image).reduced(to: Self.maxColors - (hasTransparency ? 1 : 0))
            palette = (hasTransparency ? [.clear] : []) + colors
            indices = Self.dither(image, palette: palette)
        }
    }

    /// The colours of the image, or nil if there are too many.
    private static func exactPalette(of image: Image) -> [Image.Pixel]? {
        var colors: Set<Image.Pixel> = []
        var palette: [Image.Pixel] = []
        var previous: Image.Pixel?
        for pixel in image.pixels where pixel != previous {
            previous = pixel
            guard colors.insert(pixel.normalized).inserted else { continue }
            guard palette.count < maxColors else { return nil }
            palette.append(pixel.normalized)
        }
        return palette
    }

    /// Finds the closest colour for each pixel, and passes the difference on to the next pixels (the
    /// Floyd-Steinberg method). On average, areas keep their original colour, so gradients don't show bands.
    private static func dither(_ image: Image, palette: [Image.Pixel]) -> [UInt8] {
        let opaque = ColorMatcher(palette, where: { $0.alpha == 255 })
        let translucent = ColorMatcher(palette, where: { (1...254).contains($0.alpha) })
        let width = image.size.width
        var indices = [UInt8](repeating: 0, count: image.size.area)
        // The differences to add to the pixels of a row, with one more on each side.
        var errors = [ColorVector](repeating: .zero, count: width + 2)
        var nextErrors = errors
        var opaqueGuess = 0
        var translucentGuess = 0

        image.pixels.withUnsafeBufferPointer { pixels in
            for y in 0..<image.size.height {
                // Every other row goes from right to left, so that the differences don't make diagonal lines.
                let direction = y.isMultiple(of: 2) ? 1 : -1
                var x = direction == 1 ? 0 : width - 1
                for _ in 0..<width {
                    defer { x += direction }
                    let pixel = pixels[y * width + x]
                    // Transparent pixels use the first colour. They also keep sprites from changing each other.
                    guard pixel.alpha > 0 else { continue }

                    var target = ColorVector(pixel) + errors[x + 1] * ditherStrength
                    target.clamp(lowerBound: .zero, upperBound: ColorVector(repeating: 255))
                    let match: (index: UInt8, vector: ColorVector)
                    if pixel.alpha == 255 {
                        target.w = 255
                        opaqueGuess = opaque.closest(to: target, guess: opaqueGuess)
                        match = opaque[opaqueGuess]
                    } else {
                        translucentGuess = translucent.closest(to: target, guess: translucentGuess)
                        match = translucent[translucentGuess]
                    }
                    indices[y * width + x] = match.index

                    let error = target - match.vector
                    errors[x + 1 + direction] += error * (7 / 16)
                    nextErrors[x + 1 - direction] += error * (3 / 16)
                    nextErrors[x + 1] += error * (5 / 16)
                    nextErrors[x + 1 + direction] += error * (1 / 16)
                }
                swap(&errors, &nextErrors)
                for index in nextErrors.indices {
                    nextErrors[index] = .zero
                }
            }
        }
        return indices
    }

    /// How much of the differences to pass on. Less than 1, as passing on everything makes the image grainy and the
    /// file larger.
    private static let ditherStrength: Float = 0.5
}

// MARK: - Colours as vectors

/// A colour whose red, green and blue are multiplied by its alpha (the last value), from 0 to 255. The distance
/// between two vectors shows how different the colours look: the colour of a nearly transparent pixel hardly counts.
private typealias ColorVector = SIMD4<Float>

private extension ColorVector {
    init(_ pixel: Image.Pixel) {
        let alpha = Float(pixel.alpha)
        self = ColorVector(Float(pixel.red), Float(pixel.green), Float(pixel.blue), 255) * (alpha / 255)
    }

    func squaredDistance(to other: ColorVector) -> Float {
        let difference = self - other
        return (difference * difference).sum()
    }
}

private extension Image.Pixel {
    init(_ vector: ColorVector, isOpaque: Bool) {
        let alpha = isOpaque ? 255 : min(max(vector.w.rounded(), 1), 254)
        func channel(_ value: Float) -> UInt8 { UInt8(min(max((value * 255 / alpha).rounded(), 0), 255)) }
        self.init(red: channel(vector.x), green: channel(vector.y), blue: channel(vector.z), alpha: UInt8(alpha))
    }

    /// The same for all the fully transparent pixels, as their colour isn't visible.
    var normalized: Image.Pixel { alpha == 0 ? .clear : self }
}

/// Finds the closest colour of a palette, without comparing with all of them.
private struct ColorMatcher {
    private var vectors: [ColorVector] = []
    private var paletteIndexes: [UInt8] = []
    /// For each colour, all the colours from the closest to the farthest, and their distance to it.
    private var neighbors: [(index: Int, distance: Float)] = []

    init(_ vectors: [ColorVector]) {
        self.vectors = vectors
        for vector in vectors {
            neighbors += vectors.enumerated()
                .map { ($0.offset, $0.element.squaredDistance(to: vector).squareRoot()) }
                .sorted { ($0.1, $0.0) < ($1.1, $1.0) }
        }
    }

    init(_ palette: [Image.Pixel], where isIncluded: (Image.Pixel) -> Bool) {
        let included = palette.enumerated().filter { isIncluded($0.element) }
        self.init(included.map { ColorVector($0.element) })
        paletteIndexes = included.map { UInt8($0.offset) }
    }

    /// The index of a colour in the palette, and its vector.
    subscript(index: Int) -> (index: UInt8, vector: ColorVector) {
        return (paletteIndexes[index], vectors[index])
    }

    /// - Parameter guess: The index of a colour that is likely to be close, which makes the search faster.
    func closest(to vector: ColorVector, guess: Int) -> Int {
        var best = guess
        var bestDistance = vectors[guess].squaredDistance(to: vector)
        // A colour that is farther than this from the guess can't be closer to the vector than the guess is.
        let limit = bestDistance.squareRoot() * 2
        for position in (guess * vectors.count)..<((guess + 1) * vectors.count) {
            let (index, distance) = neighbors[position]
            if distance >= limit { break }
            let candidate = vectors[index].squaredDistance(to: vector)
            if candidate < bestDistance {
                best = index
                bestDistance = candidate
            }
        }
        return best
    }
}

// MARK: - Choosing the palette

/// The colours of an image that aren't fully transparent, with the similar ones already grouped for speed.
private struct ColorGroups {
    private struct Group {
        /// The average colour.
        var vector: ColorVector
        /// The number of pixels.
        var weight: Float
    }

    /// Groups that will share colours of the palette, and how different they are.
    private struct Box {
        var groups: ArraySlice<Group>
        /// The sum of the squared distances to the average, for each of red, green, blue and alpha.
        let spread: ColorVector
        let average: ColorVector
        let isOpaque: Bool

        init(_ groups: ArraySlice<Group>, isOpaque: Bool) {
            self.groups = groups
            self.isOpaque = isOpaque
            let weight = groups.reduce(0) { $0 + $1.weight }
            let average = groups.reduce(ColorVector.zero) { $0 + $1.vector * $1.weight } / weight
            self.average = average
            spread = groups.reduce(ColorVector.zero) {
                let difference = $1.vector - average
                return $0 + difference * difference * $1.weight
            }
        }

        /// Cuts the box in two at its average, along the value that varies the most.
        func split() -> (Box, Box) {
            let axis = (0..<4).max { spread[$0] < spread[$1] }!
            var groups = groups
            let middle = groups.partition { $0.vector[axis] > average[axis] }
            return (Box(groups[..<middle], isOpaque: isOpaque), Box(groups[middle...], isOpaque: isOpaque))
        }
    }

    private var opaque: [Group] = []
    private var translucent: [Group] = []

    init(_ image: Image) {
        // 32 levels for each of red, green, blue and alpha, and one more alpha level for opaque pixels.
        var averages = [ColorVector](repeating: .zero, count: 33 << 15)
        var counts = [Float](repeating: 0, count: averages.count)
        var usedIndexes: [Int] = []
        for pixel in image.pixels where pixel.alpha > 0 {
            let alphaLevel = pixel.alpha == 255 ? 32 : Int(pixel.alpha >> 3)
            let index = alphaLevel << 15 | Int(pixel.red >> 3) << 10 | Int(pixel.green >> 3) << 5 | Int(pixel.blue >> 3)
            if counts[index] == 0 { usedIndexes.append(index) }
            counts[index] += 1
            // Updates the average, as adding millions of pixels to one sum isn't precise enough.
            averages[index] += (ColorVector(pixel) - averages[index]) / counts[index]
        }
        for index in usedIndexes.sorted() {
            let group = Group(vector: averages[index], weight: counts[index])
            if index >> 15 == 32 {
                opaque.append(group)
            } else {
                translucent.append(group)
            }
        }
    }

    /// Chooses the colours that represent the groups best.
    func reduced(to maxColors: Int) -> [Image.Pixel] {
        // Opaque and translucent colours are never mixed, so that opaque pixels stay opaque.
        var boxes: [Box] = []
        if !opaque.isEmpty { boxes.append(Box(opaque[...], isOpaque: true)) }
        if !translucent.isEmpty { boxes.append(Box(translucent[...], isOpaque: false)) }
        while boxes.count < maxColors {
            let index = boxes.indices.max { boxes[$0].spread.sum() < boxes[$1].spread.sum() }!
            guard boxes[index].spread.sum() > 0, boxes[index].groups.count > 1 else { break }
            let (first, second) = boxes[index].split()
            guard !first.groups.isEmpty, !second.groups.isEmpty else { break }
            boxes[index] = first
            boxes.append(second)
        }

        return [(opaque, true), (translucent, false)].flatMap { groups, isOpaque in
            let averages = boxes.filter { $0.isOpaque == isOpaque }.map(\.average)
            return Self.improve(averages, for: groups).map { Image.Pixel($0, isOpaque: isOpaque) }
        }
    }

    /// Moves each colour to the average of the groups that are the closest to it, several times (the k-means
    /// method).
    private static func improve(_ colors: [ColorVector], for groups: [Group]) -> [ColorVector] {
        guard !colors.isEmpty else { return [] }
        var colors = colors
        var closest = [Int](repeating: 0, count: groups.count)
        for _ in 0..<12 {
            let matcher = ColorMatcher(colors)
            var sums = [ColorVector](repeating: .zero, count: colors.count)
            var weights = [Float](repeating: 0, count: colors.count)
            for (index, group) in groups.enumerated() {
                let color = matcher.closest(to: group.vector, guess: closest[index])
                closest[index] = color
                sums[color] += group.vector * group.weight
                weights[color] += group.weight
            }
            for color in colors.indices where weights[color] > 0 {
                colors[color] = sums[color] / weights[color]
            }
        }
        return colors
    }
}
