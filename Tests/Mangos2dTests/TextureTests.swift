import Testing
import Foundation
import SDL
import Mockable
@testable import Mangos2d

struct TextureTests {
    @MainActor
    struct TextureCacheIntegrationTests {
        @Test
        func texturesFromSamePathAreCached() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 100, height: 50)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            sdl = mockSDL

            let texture1 = TextureCache.shared.addTexture(atPath: "test_sprite.png")

            let texture2 = TextureCache.shared.addTexture(atPath: "test_sprite.png")

            #expect(texture1 === texture2)
        }
    }

    struct SizeTests {
        @Test
        func sizeReturnsCorrectSizeWhenLoaded() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 300, height: 400)

            given(mockSDL).destroy(surface: .any).willReturn()

            sdl = mockSDL
            let texture = Texture(surface: mockSurface)
            
            let size = texture.size
            
            #expect(size.width == 300)
            #expect(size.height == 400)
        }
        
        @Test
        func sizeReturnsCorrectSizeWhenReady() throws {
            let mockSDL = MockSDL()
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 500, height: 600)
            let mockTexture = createMockTexture(width: 500, height: 600)

            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroy(texture: .any).willReturn()

            sdl = mockSDL
            let texture = Texture(surface: mockSurface)

            // Get the texture to transition to texture state
            _ = texture.sdlTexture(with: mockRenderer)
            
            let size = texture.size
            
            #expect(size.width == 500)
            #expect(size.height == 600)
        }
    }
    
    
    struct TextureWithRendererTests {
        @Test
        func textureCreatesTextureWhenLoaded() throws {
            let mockSDL = MockSDL()
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 200, height: 200)
            let mockTexture = createMockTexture(width: 200, height: 200)

            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroy(texture: .any).willReturn()

            sdl = mockSDL
            let texture = Texture(surface: mockSurface)
            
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

            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroy(texture: .any).willReturn()

            sdl = mockSDL
            let texture = Texture(surface: mockSurface)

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
        func stateTransitionsCorrectlySurfaceToTexture() throws {
            let mockSDL = MockSDL()
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 100, height: 100)
            let mockTexture = createMockTexture(width: 100, height: 100)

            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroy(texture: .any).willReturn()

            sdl = mockSDL
            let texture = Texture(surface: mockSurface)

            // Start in surface state - check size
            let sizeAfterLoad = texture.size
            #expect(sizeAfterLoad.width == 100)
            
            // Now in surface state - trigger texture creation
            let textureResult = texture.sdlTexture(with: mockRenderer)
            #expect(textureResult == mockTexture)
            verify(mockRenderer).createTexture(from: .any).called(1)
            
            // Now in texture state - subsequent calls should not create new texture
            let textureResult2 = texture.sdlTexture(with: mockRenderer)
            #expect(textureResult2 == mockTexture)
            verify(mockRenderer).createTexture(from: .any).called(1) // Still only called once
        }
    }
    
    struct ResourceCleanupTests {
        @Test
        func destroysSurfaceWhenDeallocatedInSurfaceState() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 100, height: 100)
            
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            
            do {
                let _ = Texture(surface: mockSurface)
            } // texture is deallocated here
            
            // Surface should be destroyed
            verify(mockSDL).destroy(surface: .value(mockSurface)).called(1)
            verify(mockSDL).destroy(texture: .any).called(0)
        }
        
        @Test
        func destroysTextureWhenDeallocatedInTextureState() throws {
            let mockSDL = MockSDL()
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 100, height: 100)
            let mockTexture = createMockTexture(width: 100, height: 100)
            
            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            
            do {
                let texture = Texture(surface: mockSurface)
                _ = texture.sdlTexture(with: mockRenderer) // Moves to texture state
            } // texture is deallocated here
            
            // Texture should be destroyed, but not surface (surface was destroyed during state transition)
            verify(mockSDL).destroy(texture: .value(mockTexture)).called(1)
            verify(mockSDL).destroy(surface: .any).called(0)
        }
    }
}
