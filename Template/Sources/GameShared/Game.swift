import Mangos2d
import SDL

@MainActor @_cdecl("Init")
public func Init() -> SDL_AppResult {
    return doCatch {
        try Director.shared.initialize(appName: "Game", appVersion: "1.0.0", appIdentifier: "com.your.Game")
        Director.shared.presentScene(StartScene())
    }
}

@MainActor @_cdecl("Iterate")
public func Iterate() -> SDL_AppResult {
    return doCatch {
        try Director.shared.iterate()
    }
}

@MainActor @_cdecl("Event")
public func Event(event: UnsafeMutablePointer<SDL_Event>?) -> SDL_AppResult {
    return doCatch {
        try Director.shared.event(event)
    }
}

@MainActor @_cdecl("Quit")
public func Quit(result: SDL_AppResult) {
    Director.shared.quit()
}
