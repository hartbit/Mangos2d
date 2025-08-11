import Foundation
import SDL
import System

let imageScale = 1.0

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
            let scaledTrimmedWidth = frame.frame.w / imageScale
            let scaledTrimmedHeight = frame.frame.h / imageScale
            let textureFrame = Rect(
                origin: Point(
                    x: frame.frame.x / imageScale,
                    y: frame.frame.y / imageScale
                ),
                size: Size(
                    width: frame.rotated ? scaledTrimmedHeight : scaledTrimmedWidth,
                    height: frame.rotated ? scaledTrimmedWidth : scaledTrimmedHeight
                )
            )

            var transform: Matrix? = nil
            if frame.rotated || frame.trimmed {
                 let scaledOffsetX = frame.spriteSourceSize.w / imageScale
                 let scaledOffsetY = frame.spriteSourceSize.h / imageScale
                transform = Matrix(
                    translation: Point(x: scaledOffsetX, y: scaledOffsetY),
                    rotation: frame.rotated ? -Double.pi * 2 : 0,
                    scale: .identity,
                    offset: Point(x: frame.rotated ? scaledTrimmedHeight : 0, y: 0)
                )
            }

            return Texture(texture: texture, frame: textureFrame, transform: transform)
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
    let spriteSourceSize: AtlasSize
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
