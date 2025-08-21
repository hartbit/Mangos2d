import SDL
import SDLImage

/// An image, decoded on the GPU, that can be used to render `SpriteNode`s.
public final class Texture {
    private enum State {
        case pending
        case loaded(surface: UnsafeMutablePointer<SDL_Surface>)
        case ready(texture: UnsafeMutablePointer<SDL_Texture>)
    }

    internal let path: String
    private var state: State

    internal init(path: String) {
        self.path = path
        state = .pending
    }

    deinit {
        switch state {
        case .pending:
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
    /// Returns a `Texture` by its path from the `TextureCache`.
    /// - Parameter path: The path of the image.
    /// - Returns: The cached or newly created `Texture`.
    @MainActor static func atPath(_ path: String) -> Texture {
        return TextureCache.shared.addTexture(atPath: path)
    }

    /// Returns the size of the texture.
    /// - Note: If the texture is not yet loaded into memory, this call will load it.
    func size() -> Size {
        switch state {
        case .pending:
            load()
            return size()
        case .loaded(surface: let surface):
            return Size(width: Double(surface.pointee.w), height: Double(surface.pointee.h))
        case .ready(texture: let texture):
            return Size(width: Double(texture.pointee.w), height: Double(texture.pointee.h))
        }
    }

    /// Preloads the texture into memory.
    // TODO: Make this function async.
    func preload() {
        switch state {
        case .pending:
            load()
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
        }
    }
}

private extension Texture {
    func load() {
        guard case .pending = state else {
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
