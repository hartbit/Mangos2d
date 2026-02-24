import SDL
import Mockable

@Mockable
public protocol Renderer {
    func setDrawColor(_ color: Color)
    func setDrawBlendMode(_ blendMode: SDL_BlendMode)
    func clear()
    func present()
    func createTexture(from surface: UnsafeMutablePointer<SDL_Surface>) -> UnsafeMutablePointer<SDL_Texture>

    func renderGeometry(
        texture: UnsafeMutablePointer<SDL_Texture>?,
        vertices: UnsafeBufferPointer<SDL_Vertex>,
        indices: UnsafeBufferPointer<Int32>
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

    func setDrawBlendMode(_ blendMode: SDL_BlendMode) {
        try! sdlCall(SDL_SetRenderDrawBlendMode(renderer, blendMode))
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

    func renderGeometry(
        texture: UnsafeMutablePointer<SDL_Texture>?,
        vertices: UnsafeBufferPointer<SDL_Vertex>,
        indices: UnsafeBufferPointer<Int32>
    ) {
        try! sdlCall(SDL_RenderGeometry(
            renderer,
            texture,
            vertices.baseAddress,
            Int32(vertices.count),
            indices.baseAddress,
            Int32(indices.count)
        ))
    }
}
