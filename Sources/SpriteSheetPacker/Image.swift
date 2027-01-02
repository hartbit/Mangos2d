import Foundation
import SDL
import SDLImage

/// An image in memory, with 8 bits for each of red, green, blue and alpha.
struct Image: Equatable {
    struct Pixel: Hashable {
        static let clear = Pixel(red: 0, green: 0, blue: 0, alpha: 0)

        var red: UInt8
        var green: UInt8
        var blue: UInt8
        var alpha: UInt8
    }

    let size: PixelSize
    /// The pixels, row by row from the top.
    private(set) var pixels: [Pixel]

    init(size: PixelSize, pixels: [Pixel]) {
        precondition(pixels.count == size.area)
        self.size = size
        self.pixels = pixels
    }

    /// Creates a transparent image.
    init(size: PixelSize) {
        self.init(size: size, pixels: Array(repeating: .clear, count: size.area))
    }

    subscript(x: Int, y: Int) -> Pixel {
        get { pixels[y * size.width + x] }
        set { pixels[y * size.width + x] = newValue }
    }
}

// MARK: - Files

extension Image {
    init(contentsOf url: URL) throws {
        let path = url.path(percentEncoded: false)
        // On Apple platforms, SDL_image loads PNG files with ImageIO, which changes the colours of pixels that
        // are partly transparent. SDL doesn't.
        let isPNG = url.pathExtension.lowercased() == "png"
        guard let loaded = isPNG ? SDL_LoadPNG(path) : IMG_Load(path) else {
            throw PackError("\(path) can't be read: \(sdlError)")
        }
        defer { SDL_DestroySurface(loaded) }
        guard let surface = SDL_ConvertSurface(loaded, SDL_PIXELFORMAT_RGBA32) else {
            throw PackError("\(path) can't be converted: \(sdlError)")
        }
        defer { SDL_DestroySurface(surface) }

        let size = PixelSize(width: Int(surface.pointee.w), height: Int(surface.pointee.h))
        let rows = surface.pointee.pixels!
        let pitch = Int(surface.pointee.pitch)
        var pixels: [Pixel] = []
        pixels.reserveCapacity(size.area)
        for y in 0..<size.height {
            let row = (rows + y * pitch).assumingMemoryBound(to: Pixel.self)
            pixels.append(contentsOf: UnsafeBufferPointer(start: row, count: size.width))
        }
        self.init(size: size, pixels: pixels)
    }

    func writePNG(to url: URL) throws {
        let path = url.path(percentEncoded: false)
        var pixels = pixels
        let isSaved = pixels.withUnsafeMutableBytes { bytes in
            let surface = SDL_CreateSurfaceFrom(
                Int32(size.width),
                Int32(size.height),
                SDL_PIXELFORMAT_RGBA32,
                bytes.baseAddress,
                Int32(size.width * MemoryLayout<Pixel>.stride)
            )
            defer { SDL_DestroySurface(surface) }
            return IMG_SavePNG(surface, path)
        }
        guard isSaved else { throw PackError("\(path) can't be written: \(sdlError)") }
    }
}

extension IndexedImage {
    func writePNG(to url: URL) throws {
        let path = url.path(percentEncoded: false)
        let colors = palette.map { SDL_Color(r: $0.red, g: $0.green, b: $0.blue, a: $0.alpha) }
        var indices = indices
        let isSaved = indices.withUnsafeMutableBytes { bytes in
            let surface = SDL_CreateSurfaceFrom(
                Int32(size.width),
                Int32(size.height),
                SDL_PIXELFORMAT_INDEX8,
                bytes.baseAddress,
                Int32(size.width)
            )
            defer { SDL_DestroySurface(surface) }
            let palette = SDL_CreatePalette(Int32(colors.count))
            defer { SDL_DestroyPalette(palette) }
            return SDL_SetPaletteColors(palette, colors, 0, Int32(colors.count))
                && SDL_SetSurfacePalette(surface, palette)
                && SDL_SavePNG(surface, path)
        }
        guard isSaved else { throw PackError("\(path) can't be written: \(sdlError)") }
    }
}

private var sdlError: String { String(cString: SDL_GetError()) }

// MARK: - Changes

extension Image {
    /// The smallest rectangle that contains all the pixels that aren't fully transparent. If there are none,
    /// it's the top-left pixel, as a sprite frame can't be empty.
    var visibleRect: PixelRect {
        var left = size.width, top = size.height, right = -1, bottom = -1
        for y in 0..<size.height {
            for x in 0..<size.width where self[x, y].alpha > 0 {
                left = min(left, x)
                right = max(right, x)
                top = min(top, y)
                bottom = y
            }
        }
        guard right >= 0 else { return PixelRect(x: 0, y: 0, width: 1, height: 1) }
        return PixelRect(x: left, y: top, width: right - left + 1, height: bottom - top + 1)
    }

    func cropped(to rect: PixelRect) -> Image {
        var pixels: [Pixel] = []
        pixels.reserveCapacity(rect.width * rect.height)
        for y in rect.y..<rect.maxY {
            pixels += self.pixels[(y * size.width + rect.x)..<(y * size.width + rect.maxX)]
        }
        return Image(size: PixelSize(width: rect.width, height: rect.height), pixels: pixels)
    }

    func rotatedClockwise() -> Image {
        var result = Image(size: size.rotated)
        for y in 0..<size.height {
            for x in 0..<size.width {
                result[size.height - 1 - y, x] = self[x, y]
            }
        }
        return result
    }

    /// Draws an image, and repeats its edge pixels around it.
    /// - Parameters:
    ///   - image: The image to draw.
    ///   - x: Where the image starts, without its border.
    ///   - y: Where the image starts, without its border.
    ///   - border: How many times to repeat the edge pixels.
    mutating func draw(_ image: Image, x: Int, y: Int, border: Int) {
        for row in -border..<(image.size.height + border) {
            let sourceRow = min(max(row, 0), image.size.height - 1)
            for column in -border..<(image.size.width + border) {
                let sourceColumn = min(max(column, 0), image.size.width - 1)
                self[x + column, y + row] = image[sourceColumn, sourceRow]
            }
        }
    }

    /// Shrinks the image. Each pixel is the average of the pixels that it covers.
    func shrunk(to newSize: PixelSize) -> Image {
        guard newSize != size else { return self }
        let columns = Self.coverage(from: size.width, to: newSize.width)
        let rows = Self.coverage(from: size.height, to: newSize.height)
        var result = Image(size: newSize)

        for (y, row) in rows.enumerated() {
            for (x, column) in columns.enumerated() {
                var red = 0.0, green = 0.0, blue = 0.0, alpha = 0.0, total = 0.0
                var hiddenRed = 0.0, hiddenGreen = 0.0, hiddenBlue = 0.0
                for (sourceY, rowWeight) in zip(row.first..., row.weights) {
                    for (sourceX, columnWeight) in zip(column.first..., column.weights) {
                        let pixel = self[sourceX, sourceY]
                        let weight = rowWeight * columnWeight
                        // The colour of a transparent pixel isn't visible, so it mustn't count.
                        let visibleWeight = weight * Double(pixel.alpha)
                        red += Double(pixel.red) * visibleWeight
                        green += Double(pixel.green) * visibleWeight
                        blue += Double(pixel.blue) * visibleWeight
                        alpha += visibleWeight
                        hiddenRed += Double(pixel.red) * weight
                        hiddenGreen += Double(pixel.green) * weight
                        hiddenBlue += Double(pixel.blue) * weight
                        total += weight
                    }
                }
                guard alpha > 0 else {
                    // Keeps the colour, as smoothing mixes it with the edges of a sprite that is scaled or rotated.
                    result[x, y] = Pixel(
                        red: UInt8((hiddenRed / total).rounded()),
                        green: UInt8((hiddenGreen / total).rounded()),
                        blue: UInt8((hiddenBlue / total).rounded()),
                        alpha: 0
                    )
                    continue
                }
                result[x, y] = Pixel(
                    red: UInt8((red / alpha).rounded()),
                    green: UInt8((green / alpha).rounded()),
                    blue: UInt8((blue / alpha).rounded()),
                    alpha: UInt8((alpha / total).rounded())
                )
            }
        }
        return result
    }

    /// For each new pixel along one side, which of the old pixels it covers, and how much of each.
    private static func coverage(from oldLength: Int, to newLength: Int) -> [(first: Int, weights: [Double])] {
        // In units of 1 / newLength of an old pixel, every limit is a whole number.
        return (0..<newLength).map { index in
            let start = index * oldLength
            let end = start + oldLength
            let first = start / newLength
            let last = (end - 1) / newLength
            let weights = (first...last).map { old in
                Double(min(end, (old + 1) * newLength) - max(start, old * newLength))
            }
            return (first, weights)
        }
    }
}
