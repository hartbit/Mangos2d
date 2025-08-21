import Testing
import Foundation
import SDL
import Mockable
@testable import Mangos2d

struct TextureTests {
    @MainActor
    struct AtPathFactoryTests {
        @Test
        func findsCachedTexture() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 100, height: 50)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            sdl = mockSDL

            let texture1 = TextureCache.shared.addTexture(atPath: "test_sprite.png")

            let texture2 = Texture.atPath("test_sprite.png")

            #expect(texture1 === texture2)
        }
    }

    struct SizeTests {
        @Test
        func sizeTriggersLoadingWhenPending() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 100, height: 200)

            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()

            sdl = mockSDL
            let texture = Texture(path: "test.png")

            let size = texture.size()
            
            verify(mockSDL).loadImage(at: .value("test.png")).called(1)
            #expect(size.width == 100)
            #expect(size.height == 200)
        }
        
        @Test
        func sizeReturnsCorrectSizeWhenLoaded() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 300, height: 400)

            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()

            sdl = mockSDL
            let texture = Texture(path: "loaded.png")
            texture.preload()
            
            let size = texture.size()
            
            #expect(size.width == 300)
            #expect(size.height == 400)
        }
        
        @Test
        func sizeReturnsCorrectSizeWhenReady() throws {
            let mockSDL = MockSDL()
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 500, height: 600)
            let mockTexture = createMockTexture(width: 500, height: 600)

            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroy(texture: .any).willReturn()

            sdl = mockSDL
            let texture = Texture(path: "ready.png")

            // Get the texture to transition to ready state
            _ = texture.sdlTexture(with: mockRenderer)
            
            let size = texture.size()
            
            #expect(size.width == 500)
            #expect(size.height == 600)
        }
    }
    
    struct PreloadTests {
        @Test
        func preloadTriggersLoadingWhenPending() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 100, height: 100)

            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()

            sdl = mockSDL
            let texture = Texture(path: "preload.png")

            texture.preload()
            
            verify(mockSDL).loadImage(at: .value("preload.png")).called(1)
        }
        
        @Test
        func preloadDoesNothingWhenAlreadyLoaded() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 100, height: 100)

            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()

            sdl = mockSDL
            let texture = Texture(path: "already_loaded.png")

            // Load first time
            texture.preload()
            
            // Load second time - should not call loader again
            texture.preload()
            
            verify(mockSDL).loadImage(at: .any).called(1)
        }
    }
    
    struct TextureWithRendererTests {
        @Test
        func textureTriggersLoadingWhenPending() throws {
            let mockSDL = MockSDL()
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 100, height: 100)
            let mockTexture = createMockTexture(width: 100, height: 100)

            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroy(texture: .any).willReturn()

            sdl = mockSDL
            let texture = Texture(path: "pending_texture.png")

            let result = texture.sdlTexture(with: mockRenderer)
            
            verify(mockSDL).loadImage(at: .value("pending_texture.png")).called(1)
            verify(mockRenderer).createTexture(from: .any).called(1)
            #expect(result == mockTexture)
        }
        
        @Test
        func textureCreatesTextureWhenLoaded() throws {
            let mockSDL = MockSDL()
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 200, height: 200)
            let mockTexture = createMockTexture(width: 200, height: 200)

            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroy(texture: .any).willReturn()

            sdl = mockSDL
            let texture = Texture(path: "loaded_texture.png")

            // Load first
            texture.preload()
            
            let result = texture.sdlTexture(with: mockRenderer)
            
            verify(mockRenderer).createTexture(from: .any).called(1)
            #expect(result == mockTexture)
        }
        
        @Test
        func textureReturnsExistingWhenReady() throws {
            let mockSDL = MockSDL()
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 300, height: 300)
            let mockTexture = createMockTexture(width: 300, height: 300)

            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroy(texture: .any).willReturn()

            sdl = mockSDL
            let texture = Texture(path: "ready_texture.png")

            // Create texture first time
            let result1 = texture.sdlTexture(with: mockRenderer)
            
            // Get texture second time - should return existing
            let result2 = texture.sdlTexture(with: mockRenderer)
            
            verify(mockRenderer).createTexture(from: .any).called(1)
            #expect(result1 == mockTexture)
            #expect(result2 == mockTexture)
        }
    }
    
    struct StateTransitionTests {
        @Test
        func stateTransitionsCorrectlyPendingToLoadedToReady() throws {
            let mockSDL = MockSDL()
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 100, height: 100)
            let mockTexture = createMockTexture(width: 100, height: 100)

            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroy(texture: .any).willReturn()

            sdl = mockSDL
            let texture = Texture(path: "state_test.png")

            // Start in pending state - trigger load via size()
            let sizeAfterLoad = texture.size()
            #expect(sizeAfterLoad.width == 100)
            verify(mockSDL).loadImage(at: .any).called(1)
            
            // Now in loaded state - trigger texture creation
            let textureResult = texture.sdlTexture(with: mockRenderer)
            #expect(textureResult == mockTexture)
            verify(mockRenderer).createTexture(from: .any).called(1)
            
            // Now in ready state - subsequent calls should not create new texture
            let textureResult2 = texture.sdlTexture(with: mockRenderer)
            #expect(textureResult2 == mockTexture)
            verify(mockRenderer).createTexture(from: .any).called(1) // Still only called once
        }
    }
    
    struct ResourceCleanupTests {
        @Test
        func destroysNothingWhenDeallocatedInPendingState() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            
            do {
                let _ = Texture(path: "pending.png")
                // Texture stays in pending state
            } // texture is deallocated here
            
            // No destroy calls should be made for pending state
            verify(mockSDL).destroy(surface: .any).called(0)
            verify(mockSDL).destroy(texture: .any).called(0)
        }
        
        @Test
        func destroysSurfaceWhenDeallocatedInLoadedState() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 100, height: 100)
            
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            
            do {
                let texture = Texture(path: "loaded.png")
                texture.preload() // Moves to loaded state
            } // texture is deallocated here
            
            // Surface should be destroyed
            verify(mockSDL).destroy(surface: .value(mockSurface)).called(1)
            verify(mockSDL).destroy(texture: .any).called(0)
        }
        
        @Test
        func destroysTextureWhenDeallocatedInReadyState() throws {
            let mockSDL = MockSDL()
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 100, height: 100)
            let mockTexture = createMockTexture(width: 100, height: 100)
            
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            
            do {
                let texture = Texture(path: "ready.png")
                _ = texture.sdlTexture(with: mockRenderer) // Moves to ready state
            } // texture is deallocated here
            
            // Texture should be destroyed, but not surface (surface was destroyed during state transition)
            verify(mockSDL).destroy(texture: .value(mockTexture)).called(1)
            verify(mockSDL).destroy(surface: .any).called(0)
        }
    }
}
