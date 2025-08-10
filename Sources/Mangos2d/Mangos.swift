import SDL
import Foundation

@inline(__always)
internal func sdlCall<T>(_ operation: @autoclosure () -> T?) throws -> T {
    guard let result = operation() else {
        let message = String(cString: SDL_GetError())
        SDL_ClearError()
        throw SDLError(message: message)
    }
    return result
}

@inline(__always)
func sdlCall(_ operation: @autoclosure () -> Bool) throws {
    guard operation() else {
        let message = String(cString: SDL_GetError())
        SDL_ClearError()
        throw SDLError(message: message)
    }
}

struct SDLError: Error, CustomStringConvertible {
  let message: String
  var description: String { "SDL failed: \(message)" }
}
