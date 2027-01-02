import Foundation
import Testing
@testable import SpriteSheetPacker

struct IndexedImageTests {
    @Test
    func keepsEveryColorWhenThereAreFewEnough() {
        // 255 colours and transparency.
        var image = Image(size: PixelSize(width: 16, height: 16))
        for index in 1..<256 {
            image[index % 16, index / 16] = Image.Pixel(red: UInt8(index), green: 7, blue: 200, alpha: UInt8(index))
        }

        let indexed = IndexedImage(image)

        #expect(indexed.palette.count == 256)
        #expect(indexed.image == image)
    }

    @Test
    func storesTransparentPixelsAsOneColor() {
        var image = Image(size: PixelSize(width: 300, height: 1))
        for x in 0..<300 {
            image[x, 0] = Image.Pixel(red: UInt8(x % 256), green: UInt8(x / 256), blue: 0, alpha: 0)
        }

        #expect(IndexedImage(image).palette == [.clear])
    }

    @Test
    func reducesColors() {
        let image = Image.gradient(size: PixelSize(width: 64, height: 64))

        let indexed = IndexedImage(image)
        let result = indexed.image

        #expect(indexed.palette.count == 256)
        for (pixel, original) in zip(result.pixels, image.pixels) {
            // Opaque pixels must stay opaque, or what's behind a tile would show through.
            #expect((pixel.alpha == 255) == (original.alpha == 255))
            #expect((pixel.alpha == 0) == (original.alpha == 0))
        }
        #expect(image.averageDifference(with: result) < 12)
    }

    @Test
    func keepsTheAverageColorOfAnArea() {
        let size = PixelSize(width: 128, height: 32)
        var image = Image(size: size)
        for y in 0..<size.height {
            for x in 0..<size.width {
                image[x, y] = Image.Pixel(red: UInt8(x * 2), green: UInt8(y * 8), blue: UInt8(255 - x), alpha: 255)
            }
        }

        let result = IndexedImage(image).image

        for y in stride(from: 0, to: size.height, by: 16) {
            for x in stride(from: 0, to: size.width, by: 16) {
                let rect = PixelRect(x: x, y: y, width: 16, height: 16)
                let difference = image.cropped(to: rect).averageRed - result.cropped(to: rect).averageRed
                #expect(abs(difference) < 4)
            }
        }
    }

    @Test
    func givesTheSameResultEachTime() {
        let image = Image.gradient(size: PixelSize(width: 64, height: 64))

        #expect(IndexedImage(image).palette == IndexedImage(image).palette)
        #expect(IndexedImage(image).indices == IndexedImage(image).indices)
    }

    @Test
    func savesAndLoads() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "IndexedImageTests-\(UUID()).png")
        defer { try? FileManager.default.removeItem(at: url) }
        let indexed = IndexedImage(Image.gradient(size: PixelSize(width: 50, height: 30)))

        try indexed.writePNG(to: url)

        #expect(try Image(contentsOf: url) == indexed.image)
        // The byte of a PNG file that gives its type: 3 means that it has a palette.
        #expect(try Data(contentsOf: url)[25] == 3)
    }
}

extension Image {
    /// An image with thousands of colours: opaque at the top, then more and more transparent.
    static func gradient(size: PixelSize) -> Image {
        var image = Image(size: size)
        for y in 0..<size.height {
            for x in 0..<size.width {
                image[x, y] = Pixel(
                    red: UInt8(x * 255 / (size.width - 1)),
                    green: UInt8(y * 255 / (size.height - 1)),
                    blue: UInt8((x + y) % 256),
                    alpha: UInt8(min(255, (size.height - 1 - y) * 510 / (size.height - 1)))
                )
            }
        }
        return image
    }

    fileprivate var averageRed: Double {
        return Double(pixels.reduce(0) { $0 + Int($1.red) }) / Double(pixels.count)
    }

    /// The average difference between the visible colours, from 0 to 255.
    fileprivate func averageDifference(with other: Image) -> Double {
        let total = zip(pixels, other.pixels).reduce(0) { total, pair in
            func visible(_ value: UInt8, _ pixel: Pixel) -> Int { Int(value) * Int(pixel.alpha) / 255 }
            let (first, second) = pair
            return total + max(
                abs(visible(first.red, first) - visible(second.red, second)),
                abs(visible(first.green, first) - visible(second.green, second)),
                abs(visible(first.blue, first) - visible(second.blue, second))
            )
        }
        return Double(total) / Double(pixels.count)
    }
}

private extension IndexedImage {
    var image: Image {
        return Image(size: size, pixels: indices.map { palette[Int($0)] })
    }
}
