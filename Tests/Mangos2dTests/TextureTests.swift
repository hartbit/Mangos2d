import Testing
import Foundation
import SDL
import Mockable
@testable import Mangos2d

@Suite(.mockingSDL)
struct TextureTests {
    @MainActor
    struct TextureCacheIntegrationTests {
        init() {
            Director.shared.displayScale = 1
            given(mockSDL).destroySurface(.any).willReturn()
        }

        @Test
        func texturesFromSamePathAreCached() throws {
            let mockSurface = createMockSurface(width: 100, height: 50)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)

            let texture1 = try TextureCache.shared.addTexture(atPath: "test_sprite.png")
            let texture2 = try TextureCache.shared.addTexture(atPath: "test_sprite.png")

            #expect(texture1 === texture2)
        }
    }

    @MainActor
    struct SizeTests {
        @Test
        func sizeReturnsCorrectSizeWhenLoaded() throws {
            let mockSurface = createMockSurface(width: 300, height: 400)
            given(mockSDL).destroySurface(.any).willReturn()

            let texture = Texture(surface: mockSurface)
            
            let size = texture.size
            
            #expect(size.width == 300)
            #expect(size.height == 400)
        }
        
        @Test
        func sizeReturnsCorrectSizeWhenReady() throws {
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 500, height: 600)
            let mockTexture = createMockSDLTexture(width: 500, height: 600)
            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroyTexture(.any).willReturn()
            given(mockSDL).destroySurface(.any).willReturn()

            let texture = Texture(surface: mockSurface)

            // Get the texture to transition to texture state
            _ = texture.sdlTexture(with: mockRenderer)
            
            let size = texture.size
            
            #expect(size.width == 500)
            #expect(size.height == 600)
        }
    }

    @MainActor
    struct TextureWithRendererTests {
        @Test
        func textureCreatesTextureWhenLoaded() throws {
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 200, height: 200)
            let mockTexture = createMockSDLTexture(width: 200, height: 200)
            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroyTexture(.any).willReturn()
            given(mockSDL).destroySurface(.any).willReturn()

            let texture = Texture(surface: mockSurface)
            
            let result = texture.sdlTexture(with: mockRenderer)
            
            verify(mockRenderer).createTexture(from: .any).called(1)
            #expect(result == mockTexture)
        }
        
        @Test
        func textureReturnsExistingWhenReady() throws {
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 300, height: 300)
            let mockTexture = createMockSDLTexture(width: 300, height: 300)
            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroyTexture(.any).willReturn()
            given(mockSDL).destroySurface(.any).willReturn()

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

    @MainActor
    struct StateTransitionTests {
        @Test
        func stateTransitionsCorrectlySurfaceToTexture() throws {
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 100, height: 100)
            let mockTexture = createMockSDLTexture(width: 100, height: 100)
            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroyTexture(.any).willReturn()
            given(mockSDL).destroySurface(.any).willReturn()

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

    @MainActor
    struct ResourceCleanupTests {
        @Test
        func destroysSurfaceWhenDeallocatedInSurfaceState() throws {
            let mockSurface = createMockSurface(width: 100, height: 100)
            given(mockSDL).destroySurface(.any).willReturn()

            do {
                let _ = Texture(surface: mockSurface)
            } // texture is deallocated here
            
            // Surface should be destroyed
            verify(mockSDL).destroySurface(.value(mockSurface)).called(1)
        }
        
        @Test
        func destroysTextureWhenDeallocatedInTextureState() throws {
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 100, height: 100)
            let mockTexture = createMockSDLTexture(width: 100, height: 100)
            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroyTexture(.any).willReturn()
            given(mockSDL).destroySurface(.any).willReturn()

            do {
                let texture = Texture(surface: mockSurface)
                _ = texture.sdlTexture(with: mockRenderer) // Moves to texture state
            } // texture is deallocated here
            
            verify(mockSDL).destroyTexture(.value(mockTexture)).called(1)
        }

        @Test
        func failedUploadKeepsTheSizeAndIsNotRetried() throws {
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 100, height: 50)
            given(mockRenderer).createTexture(from: .any).willReturn(nil)
            given(mockSDL).destroySurface(.any).willReturn()

            do {
                let texture = Texture(surface: mockSurface)
                #expect(texture.sdlTexture(with: mockRenderer) == nil)
                #expect(texture.sdlTexture(with: mockRenderer) == nil)
                #expect(texture.size == Size(width: 100, height: 50))
            }

            verify(mockRenderer).createTexture(from: .any).called(1)
            verify(mockSDL).destroySurface(.value(mockSurface)).called(1)
        }

        @Test
        func destroysSurfaceOnceUploaded() throws {
            let mockRenderer = MockRenderer()
            let mockSurface = createMockSurface(width: 100, height: 100)
            let mockTexture = createMockSDLTexture(width: 100, height: 100)
            given(mockRenderer).createTexture(from: .any).willReturn(mockTexture)
            given(mockSDL).destroyTexture(.any).willReturn()
            given(mockSDL).destroySurface(.any).willReturn()

            do {
                let texture = Texture(surface: mockSurface)
                _ = texture.sdlTexture(with: mockRenderer)
                verify(mockSDL).destroySurface(.value(mockSurface)).called(1)
                _ = texture.sdlTexture(with: mockRenderer)
            }

            verify(mockSDL).destroySurface(.value(mockSurface)).called(1)
        }
    }
}
