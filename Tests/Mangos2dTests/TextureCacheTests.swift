import Testing
import Foundation
import SDL
import Mockable
@testable import Mangos2d

struct TextureCacheTests {
    @MainActor
    struct SetTextureTests {
        @Test
        func setTextureWithTextureParameterAddsToCache() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared

            let texture = Texture(path: "external.png")
            cache.addTexture(texture, forKey: "external_key")

            let retrievedTexture = cache.texture(forKey: "external_key")
            #expect(texture === retrievedTexture)
        }
        
        @Test
        func setTextureWithTextureParameterCanUseAnyKey() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared

            let texture = Texture(path: "assets/sprite.png")
            cache.addTexture(texture, forKey: "my_sprite")

            let retrievedTexture = cache.texture(forKey: "my_sprite")
            #expect(texture === retrievedTexture)
            
            // Should not be found by path
            let notFound = cache.texture(forKey: "assets/sprite.png")
            #expect(notFound == nil)
        }
        
        @Test
        func setTextureUsesPathAsDefaultKey() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared

            let setTexture = cache.addTexture(atPath: "default_key.png")
            let retrievedTexture = cache.texture(forKey: "default_key.png")
            
            #expect(setTexture === retrievedTexture)
        }
        
        @Test
        func setTextureUsesCustomKey() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared

            let setTexture = cache.addTexture(atPath: "assets/sprite.png", forKey: "sprite")
            let retrievedTexture = cache.texture(forKey: "sprite")
            
            #expect(setTexture === retrievedTexture)
        }
        
        @Test
        func setTextureWithCustomKeyNotFoundByPath() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared

            _ = cache.addTexture(atPath: "assets/sprite.png", forKey: "custom_key")
            let retrievedTexture = cache.texture(forKey: "assets/sprite.png")
            
            #expect(retrievedTexture == nil)
        }
    }
    
    @MainActor
    struct TextureRetrievalTests {
        @Test
        func textureForKeyReturnsNilWhenNotFound() throws {
            let mockSDL = MockSDL()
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

            // Set texture, preload it, and let it go out of scope
            do {
                let texture = cache.addTexture(atPath: "weak_test.png")
                texture.preload()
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

            var firstTexture: Texture?
            
            // Create first texture and preload it
            firstTexture = cache.addTexture(atPath: "lifecycle.png")
            firstTexture!.preload()
            
            // Release the strong reference
            firstTexture = nil
            
            // Set texture again - should create new instance
            let secondTexture = cache.addTexture(atPath: "lifecycle.png", forKey: "lifecycle2")
            secondTexture.preload()
            
            // Should have loaded the image twice (once for each texture instance)
            verify(mockSDL).loadImage(at: .value("lifecycle.png")).called(2)
        }
    }

    @MainActor
    struct CacheManagementTests {
        @Test
        func removeTextureRemovesFromCache() throws {
            let mockSDL = MockSDL()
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
