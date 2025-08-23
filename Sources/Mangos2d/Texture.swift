import SDL
import SDLImage

/// An image, decoded on the GPU, that can be used to render `SpriteNode`s.
public final class Texture {
    private enum State {
        case loaded(surface: UnsafeMutablePointer<SDL_Surface>)
        case ready(texture: UnsafeMutablePointer<SDL_Texture>)
    }

    private var state: State

    internal init(surface: UnsafeMutablePointer<SDL_Surface>) {
        state = .loaded(surface: surface)
    }

    deinit {
        switch state {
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

    /// The size of the texture.
    var size: Size {
        switch state {
        case .loaded(surface: let surface):
            return Size(width: Double(surface.pointee.w), height: Double(surface.pointee.h))
        case .ready(texture: let texture):
            return Size(width: Double(texture.pointee.w), height: Double(texture.pointee.h))
        }
    }

}

internal extension Texture {
    func sdlTexture<R: Renderer>(with renderer: R) -> UnsafeMutablePointer<SDL_Texture> {
        switch state {
        case .loaded:
            createTexture(with: renderer)
            return sdlTexture(with: renderer)
        case .ready(texture: let texture):
            return texture
        }
    }
}

private extension Texture {
    func createTexture<R: Renderer>(with renderer: R) {
        guard case .loaded(let surface) = state else {
            preconditionFailure("expected loaded state")
        }

        let texture = renderer.createTexture(from: surface)
        state = .ready(texture: texture)
    }
}
