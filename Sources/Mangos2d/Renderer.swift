import SDL
import Mockable

@Mockable
public protocol Renderer {
    func setDrawColor(_ color: Color)
    func clear()
    func present()
    func createTexture(from surface: UnsafeMutablePointer<SDL_Surface>) -> UnsafeMutablePointer<SDL_Texture>

    /// Copy a portion of the source texture to the current rendering target, with rotation and flipping, at subpixel
    /// precision.
    /// - Parameters:
    ///     - texture: The source texture.
    ///     - sourceRect: A pointer to the source rectangle, or nil for the entire texture.
    ///     - targetTopLeft: T pointer to a point indicating where the top-left corner of sourceRect should be mapped
    ///     to, or nil for the rendering target's origin.
    ///     - targetTopRight: A pointer to a point indicating where the top-right corner of sourceRect should be mapped
    ///     to, or nil for the rendering target's top-right corner.
    ///     - targetBottomLeft: A pointer to a point indicating where the bottom-left corner of srcrect should be mapped
    ///     to, or nil for the rendering target's bottom-left corner.
    func renderTexture(
        _ texture: UnsafeMutablePointer<SDL_Texture>,
        sourceRect: UnsafePointer<SDL_FRect>?,
        targetTopLeft: UnsafePointer<SDL_FPoint>?,
        targetTopRight: UnsafePointer<SDL_FPoint>?,
        targetBottomLeft: UnsafePointer<SDL_FPoint>?
    )
}

internal class SDLRenderer: Renderer {
    internal let renderer: OpaquePointer
    
    init(_ renderer: OpaquePointer) {
        self.renderer = renderer
    }

    deinit {
        SDL_DestroyRenderer(renderer)
    }

    func setVSync(interval: Int32) {
        try! sdlCall(SDL_SetRenderVSync(renderer, interval))
    }

    func setDrawColor(_ color: Color) {
        try! sdlCall(SDL_SetRenderDrawColor(
            renderer,
            toByte(color.red),
            toByte(color.green),
            toByte(color.blue),
            toByte(color.alpha)
        ))
    }
    
    func clear() {
        try! sdlCall(SDL_RenderClear(renderer))
    }
    
    func present() {
        try! sdlCall(SDL_RenderPresent(renderer))
    }

    func createTexture(from surface: UnsafeMutablePointer<SDL_Surface>) -> UnsafeMutablePointer<SDL_Texture> {
        return try! sdlCall(SDL_CreateTextureFromSurface(renderer, surface))
    }

    func renderTexture(
        _ texture: UnsafeMutablePointer<SDL_Texture>,
        sourceRect: UnsafePointer<SDL_FRect>?,
        targetTopLeft: UnsafePointer<SDL_FPoint>?,
        targetTopRight: UnsafePointer<SDL_FPoint>?,
        targetBottomLeft: UnsafePointer<SDL_FPoint>?
    ) {
        SDL_RenderTextureAffine(
            renderer,
            texture,
            sourceRect,
            targetTopLeft,
            targetTopRight,
            targetBottomLeft
        )
    }
}

@inline(__always)
fileprivate func toByte(_ component: Double) -> UInt8 {
    return UInt8(min(max(component * 255, 0), 255))
}
