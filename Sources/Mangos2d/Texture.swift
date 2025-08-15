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

    /// Gets a rectangle (in pixels) that defines the portion of the texture used to render its image.
    /// - Note: The default value is `nil` and covers the entire texture. You cannot set this value directly; to use
    /// only a portion of a texture, use the init(texture:frame:transform:) method to create a new texture.
    public let frame: Rect?

    /// Gets the intended rendering size for the texture.
    /// - Note: The default value is `nil` and uses the texture's actual size. For atlas textures, this represents
    /// the original sprite size before packing. You cannot set this value directly; to specify a target size,
    /// use the init(texture:frame:transform:targetSize:) method to create a new texture.
    public let targetSize: Size?

    private var state: State
    private let rotated: Bool
    private let trimOffset: Point

    /// Create a new texture object from an image file stored in the assets.
    /// - Parameter path: The path to the image file.
    /// - Note: Does not check that the image file exists or is valid. Future function calls will crash if it is not the
    /// case.
    public init(path: String) {
        self.state = .pending(path: path)
        self.frame = nil
        self.targetSize = nil
        self.rotated = false
        self.trimOffset = .zero
    }

    /// Creates a new texture from a sub-rectangle of an existing texture and/or by applying a transformation to an
    /// existing texture.
    /// - Parameters:
    ///     - texture: The texture to create the new texture from.
    ///     - frame: A rectangle in pixels that specifies the portion of the texture to use, or `nil` to use the whole
    ///     texture.
    ///     - targetSize: The intended rendering size for the texture, or `nil` to use the texture's actual size.
    public init(texture: Texture, frame: Rect?, targetSize: Size? = nil, rotated: Bool, trimOffset: Point) {
        self.state = .reference(other: texture)
        self.frame = frame
        self.targetSize = targetSize
        self.rotated = rotated
        self.trimOffset = trimOffset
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
        let targetSize = self.targetSize ?? self.size()
        let scale = Scale(x: size.width / targetSize.width, y: size.height / targetSize.height)
        let rotation = rotated ? Double.pi / 2 : 0
        let frameSize = frame?.size ?? self.size()
        let rotatedFrameSize = rotated ? Size(width: frameSize.height, height: frameSize.width) : frameSize
        let translation = Point(
            x: (rotatedFrameSize.width - targetSize.width) / 2 + trimOffset.x,
            y: (rotatedFrameSize.height - targetSize.height) / 2 + trimOffset.y,
        )
        let anchorOffset = Point(x: (0.5 - anchorPoint.x) * size.width, y: (0.5 - anchorPoint.y) * size.height)
        return Matrix(translation: anchorOffset, rotation: 0, scale: .identity, offset: .zero) *
            Matrix(translation: .zero, rotation: 0, scale: scale, offset: .zero) *
            Matrix(translation: translation, rotation: 0, scale: .identity, offset: .zero) *
            Matrix(translation: .zero, rotation: rotation, scale: .identity, offset: .zero)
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
