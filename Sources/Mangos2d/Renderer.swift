import SDL
import Mockable

@Mockable
public protocol Renderer {
    func setDrawColor(_ color: Color)
    func setDrawBlendMode(_ blendMode: SDL_BlendMode)
    func setViewport(_ rect: SDL_Rect?)
    func fillRect(_ rect: SDL_FRect?)
    func clear()
    func present()

    /// Uploads a surface to the GPU.
    /// - Returns: The texture, or nil if the GPU refused it, for example because it's too big. The reason is logged.
    func createTexture(from surface: UnsafeMutablePointer<SDL_Surface>) -> UnsafeMutablePointer<SDL_Texture>?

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

    func setViewport(_ rect: SDL_Rect?) {
        if var rect {
            try! sdlCall(SDL_SetRenderViewport(renderer, &rect))
        } else {
            try! sdlCall(SDL_SetRenderViewport(renderer, nil))
        }
    }

    func fillRect(_ rect: SDL_FRect?) {
        if var rect {
            try! sdlCall(SDL_RenderFillRect(renderer, &rect))
        } else {
            try! sdlCall(SDL_RenderFillRect(renderer, nil))
        }
    }

    func clear() {
        try! sdlCall(SDL_RenderClear(renderer))
    }

    func present() {
        try! sdlCall(SDL_RenderPresent(renderer))
    }

    func createTexture(from surface: UnsafeMutablePointer<SDL_Surface>) -> UnsafeMutablePointer<SDL_Texture>? {
        do {
            return try sdlCall(SDL_CreateTextureFromSurface(renderer, surface))
        } catch {
            logError("A \(surface.pointee.w)x\(surface.pointee.h) texture can't be drawn: \(error)")
            return nil
        }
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
