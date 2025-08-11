import SDL
import Mockable

@Mockable
public protocol Renderer {
    func setDrawColor(_ color: Color)
    func clear()
    func present()
    func createTexture(from surface: UnsafeMutablePointer<SDL_Surface>) -> UnsafeMutablePointer<SDL_Texture>

    /// Set an additional color value multiplied into render copy operations.
    /// - Parameters:
    ///     - texture: The texture to update.
    ///     - color: The color value multiplied into copy operations.
    func setTextureColor(_ texture: UnsafeMutablePointer<SDL_Texture>, color: Color)

    /// Set an additional alpha value multiplied into render copy operations.
    /// - Parameters:
    ///     - texture: The texture to update.
    ///     - alpha: The source alpha value multiplied into copy operations.
    func setTextureAlpha(_ texture: UnsafeMutablePointer<SDL_Texture>, alpha: Double)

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
        try! sdlCall(SDL_SetRenderDrawColorFloat(
            renderer,
            Float(color.red),
            Float(color.green),
            Float(color.blue),
            Float(color.alpha)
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

    func setTextureColor(_ texture: UnsafeMutablePointer<SDL_Texture>, color: Color) {
        try! sdlCall(SDL_SetTextureColorModFloat(texture, Float(color.red), Float(color.green), Float(color.blue)))
    }

    func setTextureAlpha(_ texture: UnsafeMutablePointer<SDL_Texture>, alpha: Double) {
        try! sdlCall(SDL_SetTextureAlphaModFloat(texture, Float(alpha)))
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
