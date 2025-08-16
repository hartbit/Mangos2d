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
        textures = definition.sprites.mapValues { sprite in
            let spriteFrame = SpriteFrame(
                frame: sprite.frame,
                originalSize: sprite.originalSize,
                rotated: sprite.rotated,
                topLeftTrim: sprite.topLeftTrim
            )
            return Texture(texture: texture, spriteFrame: spriteFrame)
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

fileprivate struct AtlasDefinition: Decodable {
    let version: Int
    let metadata: AtlasMetadata
    let sprites: [String: AtlasSprite]
}

fileprivate struct AtlasMetadata: Decodable {
    let image: String
    let scale: String
    let hash: String
}

fileprivate struct AtlasSprite: Decodable {
    let frame: Rect
    let rotated: Bool
    let topLeftTrim: Point
    let originalSize: Size
}

extension Rect: Decodable {
    private enum CodingKeys: CodingKey {
        case x, y, width, height
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            x: try values.decode(Double.self, forKey: .x),
            y: try values.decode(Double.self, forKey: .y),
            width: try values.decode(Double.self, forKey: .width),
            height: try values.decode(Double.self, forKey: .height)
        )
    }
}

extension Point: Decodable {
    private enum CodingKeys: CodingKey {
        case x, y
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            x: try values.decode(Double.self, forKey: .x),
            y: try values.decode(Double.self, forKey: .y)
        )
    }
}

extension Size: Decodable {
    private enum CodingKeys: CodingKey {
        case width, height
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            width: try values.decode(Double.self, forKey: .width),
            height: try values.decode(Double.self, forKey: .height)
        )
    }
}
