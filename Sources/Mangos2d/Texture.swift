import SDL
import SDLImage

/// An image, decoded on the GPU, that can be used to render `SpriteNode`s.
public final class Texture {
    private enum State {
        case surface(UnsafeMutablePointer<SDL_Surface>)
        case callback(Size, (any Renderer) -> UnsafeMutablePointer<SDL_Texture>?)
        case texture(UnsafeMutablePointer<SDL_Texture>)
        /// The texture couldn't be created. It isn't tried again, as it would fail on every frame.
        case failed(Size)
    }

    private var state: State

    public let contentScaleFactor: Int

    internal init(surface: UnsafeMutablePointer<SDL_Surface>, contentScaleFactor: Int = 1) {
        self.contentScaleFactor = contentScaleFactor
        state = .surface(surface)
    }

    internal init(size: Size, createTexture: @escaping (any Renderer) -> UnsafeMutablePointer<SDL_Texture>?) {
        self.contentScaleFactor = 1
        state = .callback(size, createTexture)
    }

    deinit {
        switch state {
        case .surface(let surface):
            sdl.destroySurface(surface)
        case .texture(let texture):
            sdl.destroyTexture(texture)
        case .callback, .failed:
            break
        }
    }
}

public extension Texture {
    /// The size of the texture.
    var size: Size {
        switch state {
        case .surface(let surface):
            return Size(width: Double(surface.pointee.w), height: Double(surface.pointee.h))
        case .texture(let texture):
            return Size(width: Double(texture.pointee.w), height: Double(texture.pointee.h))
        case .callback(let size, _), .failed(let size):
            return size
        }
    }

}

internal extension Texture {
    /// Returns the texture to draw, creating it on first use, or nil if it couldn't be created.
    func sdlTexture<R: Renderer>(with renderer: R) -> UnsafeMutablePointer<SDL_Texture>? {
        switch state {
        case .surface(let surface):
            let texture = renderer.createTexture(from: surface)
            state = texture.map(State.texture) ?? .failed(size)
            sdl.destroySurface(surface)
            return texture
        case .texture(let texture):
            return texture
        case .callback(_, let createTexture):
            let texture = createTexture(renderer)
            state = texture.map(State.texture) ?? .failed(size)
            return texture
        case .failed:
            return nil
        }
    }
}
