import SDL
import SDLImage

/// An image, decoded on the GPU, that can be used to render SpriteNodes.
public final class Texture {
    fileprivate enum State {
        case pending(path: String)
        case loaded(surface: UnsafeMutablePointer<SDL_Surface>)
        case ready(texture: UnsafeMutablePointer<SDL_Texture>)
        case reference(other: Texture)
    }

    /// Gets the sprite frame information for atlas textures.
    /// - Note: The default value is `nil` for standalone textures. For atlas textures, contains frame, size, rotation, and trim information.
    public let spriteFrame: SpriteFrame?
    
    /// Gets a rectangle (in pixels) that defines the portion of the texture used to render its image.
    /// - Note: The default value is `nil` and covers the entire texture. You cannot set this value directly; to use
    /// only a portion of a texture, use the init(texture:spriteFrame:) method to create a new texture.
    public var frame: Rect? {
        return spriteFrame?.frame
    }

    private var state: State

    /// Create a new texture object from an image file stored in the assets.
    /// - Parameter path: The path to the image file.
    /// - Note: Does not check that the image file exists or is valid. Future function calls will crash if it is not the
    /// case.
    public init(path: String) {
        self.state = .pending(path: path)
        self.spriteFrame = nil
    }

    /// Creates a new texture from a sub-rectangle of an existing texture with sprite frame information.
    /// - Parameters:
    ///     - texture: The texture to create the new texture from.
    ///     - spriteFrame: The sprite frame information describing how to extract and render the texture.
    public init(texture: Texture, spriteFrame: SpriteFrame) {
        self.state = .reference(other: texture)
        self.spriteFrame = spriteFrame
    }

    deinit {
        switch state {
        case .pending, .reference:
            // Nothing to do.
            return
        case .loaded(surface: let surface):
            sdl.destroy(surface: surface)
        case .ready(texture: let texture):
            sdl.destroy(texture: texture)
        }
    }
}

public extension Texture {
    /// Returns the size of the texture.
    /// - Note: If the texture is not yet loaded into memory, this call will load it.
    /// - Note: The applied texture might be smaller than this when coming from a TextureAtlas.
    func size() -> Size {
        switch state {
        case .pending:
            load()
            return size()
        case .loaded(surface: let surface):
            return Size(width: Double(surface.pointee.w), height: Double(surface.pointee.h))
        case .ready(texture: let texture):
            return Size(width: Double(texture.pointee.w), height: Double(texture.pointee.h))
        case .reference(other: let other):
            return other.size()
        }
    }

    /// Preloads the texture into memory.
    func preload() {
        switch state {
        case .pending:
            load()
        case .reference(other: let other):
            other.preload()
        default:
            // Already loaded.
            return
        }
    }
}

internal extension Texture {
    func sdlTexture<R: Renderer>(with renderer: R) -> UnsafeMutablePointer<SDL_Texture> {
        switch state {
        case .pending:
            load()
            return sdlTexture(with: renderer)
        case .loaded:
            createTexture(with: renderer)
            return sdlTexture(with: renderer)
        case .ready(texture: let texture):
            return texture
        case .reference(other: let other):
            return other.sdlTexture(with: renderer)
        }
    }

    func getTransform(size: Size, anchorPoint: Point) -> Matrix {
        let anchorOffset = Point(x: (0.5 - anchorPoint.x) * size.width, y: (0.5 - anchorPoint.y) * size.height)
        let targetSize = spriteFrame?.originalSize ?? self.size()
        let scale = Scale(x: size.width / targetSize.width, y: size.height / targetSize.height)
        let transform = Matrix(translation: anchorOffset, rotation: 0, scale: .identity, offset: .zero) *
            Matrix(translation: .zero, rotation: 0, scale: scale, offset: .zero)

        if let spriteFrame = self.spriteFrame {
            // Atlas texture with sprite frame information
            let targetSize = spriteFrame.originalSize
            let rotation = spriteFrame.rotated ? Double.pi / 2 : 0
            let frameSize = spriteFrame.frame.size
            let rotatedFrameSize = spriteFrame.rotated ? Size(width: frameSize.height, height: frameSize.width) : frameSize
            let translation = Point(
                x: (rotatedFrameSize.width - targetSize.width) / 2 + spriteFrame.topLeftTrim.x,
                y: (rotatedFrameSize.height - targetSize.height) / 2 + spriteFrame.topLeftTrim.y,
            )
            return transform *
                Matrix(translation: translation, rotation: 0, scale: .identity, offset: .zero) *
                Matrix(translation: .zero, rotation: rotation, scale: .identity, offset: .zero)
        } else {
            return transform
        }
    }
}

private extension Texture {
    func load() {
        guard case .pending(let path) = state else {
            preconditionFailure("expected pending state")
        }

        let surface = sdl.loadImage(at: path)
        state = .loaded(surface: surface)
    }

    func createTexture<R: Renderer>(with renderer: R) {
        guard case .loaded(let surface) = state else {
            preconditionFailure("expected loaded state")
        }

        let texture = renderer.createTexture(from: surface)
        state = .ready(texture: texture)
    }
}

public struct TextureNotFoundError: Error, Equatable {
    let path: String
}
