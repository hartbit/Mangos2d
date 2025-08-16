import Foundation
import SDL
import System

public final class TextureAtlas {
    private let texture: Texture
    private let textures: [String: Texture]

    public init(path: String) {
        let data = sdl.loadFile(at: path)
        let definition = try! decoder.decode(AtlasDefinition.self, from: data)
        precondition(definition.version == 1, "invalid format version")
        let imagePath = FilePath(path).removingLastComponent().appending(definition.metadata.image).string
        let texture = Texture(path: imagePath)
        self.texture = texture
        textures = definition.sprites.mapValues { frame in
            let scaledTrimmedWidth = frame.frame.width
            let scaledTrimmedHeight = frame.frame.height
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

            let targetSize = Size(width: frame.originalSize.width, height: frame.originalSize.height)
            let trimOffset = Point(x: frame.topLeftTrim.x, y: frame.topLeftTrim.y)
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
    let version: Int
    let metadata: AtlasMetadata
    let sprites: [String: AtlasSprite]
}

fileprivate struct AtlasMetadata: Codable {
    let image: String
    let scale: String
    let hash: String
}

fileprivate struct AtlasSprite: Codable {
    let frame: AtlasFrame
    let rotated: Bool
    let topLeftTrim: AtlasPoint
    let originalSize: AtlasSize
}

fileprivate struct AtlasFrame: Codable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
}

fileprivate struct AtlasPoint: Codable {
    let x: Double
    let y: Double
}

fileprivate struct AtlasSize: Codable {
    let width: Double
    let height: Double
}
