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

    /// Gets the transformation matrix to apply to the texture before it is rendered.
    /// - Note: The default value is `nil` and corresponds to no transformation. You cannot set this value directly; to
    /// apply a transformation to a texture, use the init(texture:frame:transform:) method to create a new texture.
    public let transform: Matrix?

    private var state: State

    /// Create a new texture object from an image file stored in the assets.
    /// - Parameter path: The path to the image file.
    /// - Note: Does not check that the image file exists or is valid. Future function calls will crash if it is not the
    /// case.
    public init(path: String) {
        self.state = .pending(path: path)
        self.frame = nil
        self.transform = nil
    }

    /// Creates a new texture from a sub-rectangle of an existing texture and/or by applying a transformation to an
    /// existing texture.
    /// - Parameters:
    ///     - texture: The texture to create the new texture from.
    ///     - frame: A rectangle in pixels that specifies the portion of the texture to use, or `nil` to use the whole
    ///     texture.
    ///     - transform: The transformation matrix to apply to the texture before rendering it, or `nil` to apply no
    ///     transformation.
    public init(texture: Texture, frame: Rect?, transform: Matrix?) {
        self.state = .reference(other: texture)
        self.frame = frame
        self.transform = transform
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
