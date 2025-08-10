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

    private var state: State
    internal let rect: Rect
    internal let transform: Matrix?
    private var frameCache: Rect?

    /// Create a new texture object from an image file stored in the assets.
    /// - Parameter path: The path to the image file.
    /// - Note: Does not check that the image file exists or is valid. Future function calls will crash if it is not the
    /// case.
    public init(path: String) {
        self.state = .pending(path: path)
        self.rect = Rect(origin: .zero, size: Size(width: 1, height: 1))
        self.transform = nil
    }

    internal init(texture: Texture, rect: Rect, transform: Matrix) {
        self.state = .reference(other: texture)
        self.rect = rect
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
    func frame() -> Rect {
        if let frameCache {
            return frameCache
        }

        let size = size()
        let frame = Rect(
            origin: Point(
                x: rect.origin.x * size.width,
                y: rect.origin.y * size.height,
            ),
            size: Size(
                width: rect.size.width * size.width,
                height: rect.size.height * size.height
            )
        )
        frameCache = frame
        return frame
    }

    func texture<R: Renderer>(with renderer: R) -> UnsafeMutablePointer<SDL_Texture> {
        switch state {
        case .pending:
            load()
            return texture(with: renderer)
        case .loaded:
            createTexture(with: renderer)
            return texture(with: renderer)
        case .ready(texture: let texture):
            return texture
        case .reference(other: let other):
            return other.texture(with: renderer)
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
