import Foundation
import Testing
@testable import SpriteSheetPacker

private let red = Image.Pixel(red: 255, green: 0, blue: 0, alpha: 255)
private let green = Image.Pixel(red: 0, green: 255, blue: 0, alpha: 255)
private let blue = Image.Pixel(red: 0, green: 0, blue: 255, alpha: 255)
private let clear = Image.Pixel.clear

private func image(_ width: Int, _ height: Int, _ pixels: [Image.Pixel]) -> Image {
    return Image(size: PixelSize(width: width, height: height), pixels: pixels)
}

struct ImageTests {
    @Test
    func findsVisiblePixels() {
        var image = Image(size: PixelSize(width: 6, height: 5))
        image[2, 1] = red
        image[4, 3] = Image.Pixel(red: 0, green: 0, blue: 0, alpha: 1)

        #expect(image.visibleRect == PixelRect(x: 2, y: 1, width: 3, height: 3))
    }

    @Test
    func keepsOnePixelOfATransparentImage() {
        let image = Image(size: PixelSize(width: 6, height: 5))

        #expect(image.visibleRect == PixelRect(x: 0, y: 0, width: 1, height: 1))
    }

    @Test
    func crops() {
        let original = image(3, 2, [clear, red, green, clear, blue, red])

        #expect(original.cropped(to: PixelRect(x: 1, y: 0, width: 2, height: 2)) == image(2, 2, [red, green, blue, red]))
    }

    @Test
    func rotatesClockwise() {
        let original = image(3, 1, [red, green, blue])

        #expect(original.rotatedClockwise() == image(1, 3, [red, green, blue]))
        #expect(original.rotatedClockwise().rotatedClockwise() == image(3, 1, [blue, green, red]))
    }

    @Test
    func repeatsEdgePixelsWhenDrawing() {
        var sheet = Image(size: PixelSize(width: 4, height: 3))

        sheet.draw(image(2, 1, [red, blue]), x: 1, y: 1, border: 1)

        let row = [red, red, blue, blue]
        #expect(sheet == image(4, 3, row + row + row))
    }

    @Test
    func shrinkingAveragesPixels() {
        let black = Image.Pixel(red: 0, green: 0, blue: 0, alpha: 255)
        let white = Image.Pixel(red: 255, green: 255, blue: 255, alpha: 255)

        // Each new pixel covers one and a half old ones.
        let shrunk = image(3, 1, [white, black, black]).shrunk(to: PixelSize(width: 2, height: 1))

        #expect(shrunk == image(2, 1, [Image.Pixel(red: 170, green: 170, blue: 170, alpha: 255), black]))
    }

    @Test
    func shrinkingKeepsTheColorOfTransparentAreas() {
        let pixel = Image.Pixel(red: 255, green: 120, blue: 10, alpha: 0)
        let image = Image(size: PixelSize(width: 4, height: 4), pixels: Array(repeating: pixel, count: 16))

        #expect(image.shrunk(to: PixelSize(width: 2, height: 2)).pixels == Array(repeating: pixel, count: 4))
    }

    @Test
    func shrinkingIgnoresTheColorOfTransparentPixels() {
        let shrunk = image(2, 1, [red, clear]).shrunk(to: PixelSize(width: 1, height: 1))

        #expect(shrunk == image(1, 1, [Image.Pixel(red: 255, green: 0, blue: 0, alpha: 128)]))
    }

    @Test
    func savesAndLoadsPNG() throws {
        let original = image(3, 2, [red, clear, green, blue, Image.Pixel(red: 10, green: 20, blue: 30, alpha: 40), red])
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID()).png")
        defer { try? FileManager.default.removeItem(at: url) }

        try original.writePNG(to: url)

        #expect(try Image(contentsOf: url) == original)
    }

    @Test
    func throwsWhenAnImageIsInvalid() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID()).png")
        try Data("not an image".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }

        #expect(throws: PackError.self) { try Image(contentsOf: url) }
    }
}
