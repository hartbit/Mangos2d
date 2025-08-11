import Foundation
import SDL
import System

public final class TextureAtlas {
    private let texture: Texture
    private let textures: [String: Texture]

    public init(path: String) {
        let data = sdl.loadFile(at: path)
        let definition = try! decoder.decode(AtlasDefinition.self, from: data)
        precondition(definition.meta.app == "https://www.codeandweb.com/texturepacker", "invalid format")
        precondition(definition.meta.version == "1.0", "invalid format version")
        let imagePath = FilePath(path).removingLastComponent().appending(definition.meta.image).string
        let texture = Texture(path: imagePath)
        self.texture = texture
        textures = definition.frames.mapValues { frame in
            let scaledTrimmedWidth = frame.frame.w
            let scaledTrimmedHeight = frame.frame.h
            let textureFrame = Rect(
                origin: Point(
                    x: frame.frame.x,
                    y: frame.frame.y
                ),
                size: Size(
                    // The width and height in the Texture Packer JSON format are the un-rotated size, so to get the
                    // frame of the rotated sprite in the texture, we need to flip them when rotated.
                    width: frame.rotated ? scaledTrimmedHeight : scaledTrimmedWidth,
                    height: frame.rotated ? scaledTrimmedWidth : scaledTrimmedHeight
                )
            )

            let targetSize = Size(width: frame.sourceSize.w, height: frame.sourceSize.h)
            let trimOffset = Point(x: frame.spriteSourceSize.x, y: frame.spriteSourceSize.y)
            return Texture(texture: texture, frame: textureFrame, targetSize: targetSize, rotated: frame.rotated, trimOffset: trimOffset)
        }
    }
}

public extension TextureAtlas {
    var textureNames: [String] {
        return Array(textures.keys)
    }

    func textureNamed(_ name: String) -> Texture {
        guard let texture = textures[name] else {
            preconditionFailure("No texture named \(name)")
        }
        return texture
    }

    func preload() {
        texture.preload()
    }
}

public struct TextureAtlasNotFoundError: Error, Equatable {
    let path: String
}

public struct TextureAtlasDecodingError: Error {
    let decodingError: Error
}

public struct TextureAtlasInvalidFormatError: Error {
}

fileprivate let decoder = JSONDecoder()

fileprivate struct AtlasDefinition: Codable {
    let meta: AtlasMeta
    let frames: [String: AtlasFrame]
}

fileprivate struct AtlasMeta: Codable {
    let app: String
    let version: String
    let image: String
}

fileprivate struct AtlasFrame: Codable {
    let sourceSize: AtlasSize
    let frame: AtlasRect
    let rotated: Bool
    let trimmed: Bool
    let spriteSourceSize: AtlasRect
}

fileprivate struct AtlasRect: Codable {
    let x: Double
    let y: Double
    let w: Double
    let h: Double
}

fileprivate struct AtlasSize: Codable {
    let w: Double
    let h: Double
}
