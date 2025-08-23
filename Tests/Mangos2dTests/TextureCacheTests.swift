import Testing
import Foundation
import SDL
import Mockable
@testable import Mangos2d

struct TextureCacheTests {
    @MainActor
    struct AddTextureTests {
        @Test
        func addTextureUsesPathAsKey() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared

            let addedTexture = cache.addTexture(atPath: "default_key.png")
            let retrievedTexture = cache.texture(forKey: "default_key.png")
            
            #expect(addedTexture === retrievedTexture)
        }
        
        @Test
        func addTextureReturnsCachedTextureWhenExists() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared

            let firstTexture = cache.addTexture(atPath: "cached.png")
            let secondTexture = cache.addTexture(atPath: "cached.png")
            
            #expect(firstTexture === secondTexture)
        }
        
        @Test
        func addTextureCreatesNewTextureWhenNotCached() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared

            let texture1 = cache.addTexture(atPath: "new1.png")
            let texture2 = cache.addTexture(atPath: "new2.png")
            
            #expect(texture1 !== texture2)
        }
    }
    
    @MainActor
    struct TextureRetrievalTests {
        @Test
        func textureForKeyReturnsNilWhenNotFound() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared

            let texture = cache.texture(forKey: "nonexistent.png")
            #expect(texture == nil)
        }
        
        @Test
        func textureForKeyReturnsSameTextureForSubsequentRequests() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared

            _ = cache.addTexture(atPath: "same.png")
            let texture1 = cache.texture(forKey: "same.png")
            let texture2 = cache.texture(forKey: "same.png")
            
            #expect(texture1 === texture2)
        }
    }

    @MainActor
    struct WeakReferenceTests {
        @Test
        func releasesTextureWhenNoStrongReferences() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 100, height: 100)
            
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared

            // Set texture and let it go out of scope
            do {
                let _ = cache.addTexture(atPath: "weak_test.png")
            } // texture is deallocated here, should destroy surface
            
            // Surface should have been destroyed when texture was deallocated
            verify(mockSDL).destroy(surface: .value(mockSurface)).called(1)
        }
        
        @Test
        func createsNewTextureAfterWeakReferenceIsNil() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 100, height: 100)
            
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared

            
            // Create first texture and release it
            do {
                let _ = cache.addTexture(atPath: "lifecycle.png")
            }
            
            // Add texture again - should create new instance
            let _ = cache.addTexture(atPath: "lifecycle.png")
            
            // Should have loaded the image twice (once for each texture instance)
            verify(mockSDL).loadImage(at: .value("lifecycle.png")).called(2)
        }
    }


    @MainActor
    struct CacheManagementTests {
        @Test
        func removeTextureRemovesFromCache() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared

            cache.addTexture(atPath: "remove_test.png")
            cache.removeTexture(forKey: "remove_test.png")
            let texture2 = cache.texture(forKey: "remove_test.png")
            
            // Should return nil after removal
            #expect(texture2 == nil)
        }
        
        @Test
        func removeAllTexturesClearsCache() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared

            cache.addTexture(atPath: "clear1.png")
            cache.addTexture(atPath: "clear2.png")

            cache.removeAllTextures()
            
            let newTexture1 = cache.texture(forKey: "clear1.png")
            let newTexture2 = cache.texture(forKey: "clear2.png")
            
            // Should return nil after clearing
            #expect(newTexture1 == nil)
            #expect(newTexture2 == nil)
        }
        
        @Test
        func removeTextureDoesNotAffectOtherTextures() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared

            let texture1 = cache.addTexture(atPath: "keep1.png")
            cache.addTexture(atPath: "remove2.png")

            cache.removeTexture(forKey: "remove2.png")
            
            let sameTexture1 = cache.texture(forKey: "keep1.png")
            let removedTexture2 = cache.texture(forKey: "remove2.png")
            
            // First texture should remain the same, second should be nil
            #expect(texture1 === sameTexture1)
            #expect(removedTexture2 == nil)
        }
    }
}


