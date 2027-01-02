import Foundation
import SDL
import Testing
@testable import Mangos2d
@testable import SpriteSheetPacker

/// Checks that the engine draws the sprites of a sheet made by `pack-sprites` like the original images.
@Suite(.usingRealSDL)
@MainActor
struct PackedSpriteSheetTests {
    @Test(arguments: [4096, 64])
    func drawsPackedSpritesLikeTheOriginalImages(maxSize: Int) throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "PackedSpriteSheetTests-\(UUID())")
        let input = folder.appending(path: "Game")
        try FileManager.default.createDirectory(at: input, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        // Tall and wide images, so that some are rotated, with different transparent borders.
        var images: [String: Image] = [:]
        for index in 0..<12 {
            let size = index.isMultiple(of: 2) ? PixelSize(width: 48, height: 16) : PixelSize(width: 14, height: 40)
            var image = Image(size: size)
            for y in (index % 3)..<(size.height - index % 4) {
                for x in (index % 5)..<(size.width - index % 2) {
                    image[x, y] = Image.Pixel(red: UInt8(x * 5), green: UInt8(y * 6), blue: UInt8(index * 20), alpha: 255)
                }
            }
            images["Sprite\(index)"] = image
            try image.writePNG(to: input.appending(path: "Sprite\(index).png"))
        }

        var options = Options(input: input)
        options.scales = [2]
        options.maxSize = maxSize
        try packSprites(options) { _ in }

        // 3 pixels are drawn for each pixel of the @2x sheet.
        Director.shared.displayScale = 6
        defer {
            Director.shared.displayScale = 1
            SpriteFrameCache.shared.removeAllSpriteFrames()
            TextureCache.shared.removeAllTextures()
        }
        let sheetPath = folder.appending(path: "Game.json").path(percentEncoded: false)
        try SpriteFrameCache.shared.addSpriteFrames(fromSheetAtPath: sheetPath)

        let frames = try images.keys.map { try #require(SpriteFrameCache.shared.spriteFrame(named: $0)) }
        #expect(frames.contains { $0.rotated })
        #expect(frames.contains { !$0.rotated })
        #expect((Set(frames.map(\.texturePath)).count > 1) == (maxSize == 64))

        for (name, image) in images {
            let drawn = try draw(SpriteNode(spriteFrameNamed: name), size: image.size)
            #expect(drawn.isClose(to: image), "\(name) is drawn differently")
        }
    }

    /// Draws a node without a window, 3 times larger than `size`. Only the middle of each group of 3x3 pixels
    /// is returned, as the software renderer isn't precise at the limit between two pixels of the texture.
    private func draw(_ sprite: SpriteNode, size: PixelSize) throws -> Image {
        let surface = try sdlCall(
            SDL_CreateSurface(Int32(size.width * 3), Int32(size.height * 3), SDL_PIXELFORMAT_RGBA32)
        )
        defer { SDL_DestroySurface(surface) }
        let renderer = PreciseSoftwareRenderer(try sdlCall(SDL_CreateSoftwareRenderer(surface)))
        // A texture belongs to the renderer that it was first drawn with.
        defer { TextureCache.shared.removeAllTextures() }

        sprite.anchorPoint = .zero
        renderer.setDrawColor(Color(red: 0, green: 0, blue: 0, alpha: 0))
        renderer.clear()
        for component in sprite.renderComponents {
            component.render(with: renderer, worldTransform: sprite.worldTransform, inheritedAlpha: 1)
        }
        renderer.present()

        var image = Image(size: size)
        for y in 0..<size.height {
            let row = (surface.pointee.pixels! + (y * 3 + 1) * Int(surface.pointee.pitch))
                .assumingMemoryBound(to: Image.Pixel.self)
            for x in 0..<size.width {
                image[x, y] = row[x * 3 + 1]
            }
        }
        return image
    }
}

/// SDL's software renderer rounds texture coordinates down to whole pixels: 46.999 becomes 46. GPUs don't.
/// This adds a small part of a pixel, so that they're rounded down to the right one. It adds more on the right
/// and bottom, as SDL does the same with the width and height.
private final class PreciseSoftwareRenderer: SDLRenderer {
    override func renderGeometry(
        texture: UnsafeMutablePointer<SDL_Texture>?,
        vertices: UnsafeBufferPointer<SDL_Vertex>,
        indices: UnsafeBufferPointer<Int32>
    ) {
        // In the order of `RenderComponent`: top left, top right, bottom right, bottom left.
        let offsets: [(x: Float, y: Float)] = [(0.01, 0.01), (0.02, 0.01), (0.02, 0.02), (0.01, 0.02)]
        let adjusted = zip(vertices, offsets).map { vertex, offset in
            var vertex = vertex
            vertex.tex_coord.x += offset.x / Float(texture!.pointee.w)
            vertex.tex_coord.y += offset.y / Float(texture!.pointee.h)
            return vertex
        }
        adjusted.withUnsafeBufferPointer {
            super.renderGeometry(texture: texture, vertices: $0, indices: indices)
        }
    }
}

private extension Image {
    /// Allows for the rounding of the renderer.
    func isClose(to other: Image) -> Bool {
        func isClose(_ first: UInt8, _ second: UInt8) -> Bool { abs(Int(first) - Int(second)) <= 2 }
        return size == other.size && zip(pixels, other.pixels).allSatisfy {
            isClose($0.red, $1.red) && isClose($0.green, $1.green)
                && isClose($0.blue, $1.blue) && isClose($0.alpha, $1.alpha)
        }
    }
}
