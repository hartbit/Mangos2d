import Foundation
import SDL
import SDLImage
import Mockable

@Mockable
internal protocol SDL {
    func loadFile(at path: String) -> Data
    func loadImage(at path: String) -> UnsafeMutablePointer<SDL_Surface>
    func destroy(surface: UnsafeMutablePointer<SDL_Surface>)
    func destroy(texture: UnsafeMutablePointer<SDL_Texture>)
}

internal class RealSDL: SDL {
    func loadFile(at path: String) -> Data {
        var dataSize: size_t = 0
        let dataPtr = try! sdlCall(SDL_LoadFile(path, &dataSize))
        return Data(bytesNoCopy: dataPtr, count: dataSize, deallocator: .custom { pointer, _ in
            SDL_free(pointer)
        })
    }

    func loadImage(at path: String) -> UnsafeMutablePointer<SDL_Surface> {
        return try! sdlCall(IMG_Load(path))
    }

    func destroy(surface: UnsafeMutablePointer<SDL_Surface>) {
        SDL_DestroySurface(surface)
    }

    func destroy(texture: UnsafeMutablePointer<SDL_Texture>) {
        SDL_DestroyTexture(texture)
    }
}

#if MOCKING
private let sdlKey = "mangos2d.sdl"
nonisolated(unsafe) private let realSDL = RealSDL()
nonisolated(unsafe) internal var sdl: SDL {
    get {
        return (Thread.current.threadDictionary[sdlKey] as? SDL) ?? realSDL
    }
    set {
        Thread.current.threadDictionary[sdlKey] = newValue
    }
}
#else
nonisolated(unsafe) internal let sdl = RealSDL()
#endif
