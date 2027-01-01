import Testing
import Foundation
import SDL
import Mockable
@testable import Mangos2d

@Suite(.mockingSDL)
struct TextureCacheTests {
    @MainActor
    struct AddTextureTests {
        init() {
            Director.shared.displayScale = 1
            given(mockSDL).destroySurface(.any).willReturn()
            given(mockSDL).destroyTexture(.any).willReturn()
        }

        @Test
        func addTextureUsesPathAsKey() throws {
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)

            let cache = TextureCache.shared

            let addedTexture = try cache.addTexture(atPath: "default_key.png")
            let retrievedTexture = cache.texture(forKey: "default_key.png")
            
            #expect(addedTexture === retrievedTexture)
        }
        
        @Test
        func addTextureReturnsCachedTextureWhenExists() throws {
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)

            let cache = TextureCache.shared

            let firstTexture = try cache.addTexture(atPath: "cached.png")
            let secondTexture = try cache.addTexture(atPath: "cached.png")
            
            #expect(firstTexture === secondTexture)
        }
        
        @Test
        func addTextureCreatesNewTextureWhenNotCached() throws {
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)

            let cache = TextureCache.shared

            let texture1 = try cache.addTexture(atPath: "new1.png")
            let texture2 = try cache.addTexture(atPath: "new2.png")
            
            #expect(texture1 !== texture2)
        }
    }
    
    @MainActor
    struct AssetResolutionTests {
        init() {
            given(mockSDL).destroySurface(.any).willReturn()
            given(mockSDL).destroyTexture(.any).willReturn()
        }

        @Test
        func addTextureResolvesToAt2x() throws {
            Director.shared.displayScale = 2
            let mockSurface = createMockSurface(width: 64, height: 64)
            given(mockSDL).getPathInfo(at: .value("sprite@2x.png")).willReturn(SDL_PathInfo())
            given(mockSDL).loadImage(at: .value("sprite@2x.png")).willReturn(mockSurface)

            let cache = TextureCache.shared
            let texture = try cache.addTexture(atPath: "sprite.png")

            #expect(texture.contentScaleFactor == 2)
        }

        @Test
        func addTextureAtExactPathSkipsResolution() throws {
            Director.shared.displayScale = 2
            let mockSurface = createMockSurface(width: 64, height: 64)
            given(mockSDL).loadImage(at: .value("sprite@2x.png")).willReturn(mockSurface)

            let cache = TextureCache.shared
            let texture = try cache.addTexture(atExactPath: "sprite@2x.png")

            // Should not have called getPathInfo since resolution is skipped
            verify(mockSDL).getPathInfo(at: .any).called(0)
            #expect(texture.contentScaleFactor == 1) // exact path doesn't set scale factor
        }

        @Test
        func cachesWithBasePathKey() throws {
            Director.shared.displayScale = 2
            let mockSurface = createMockSurface(width: 64, height: 64)
            given(mockSDL).getPathInfo(at: .value("sprite@2x.png")).willReturn(SDL_PathInfo())
            given(mockSDL).loadImage(at: .value("sprite@2x.png")).willReturn(mockSurface)

            let cache = TextureCache.shared
            let texture1 = try cache.addTexture(atPath: "sprite.png")
            let texture2 = cache.texture(forKey: "sprite.png")

            #expect(texture1 === texture2)
        }
    }

    @MainActor
    struct TextureRetrievalTests {
        init() {
            Director.shared.displayScale = 1
            given(mockSDL).destroySurface(.any).willReturn()
        }

        @Test
        func textureForKeyReturnsNilWhenNotFound() throws {
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)

            let cache = TextureCache.shared

            let texture = cache.texture(forKey: "nonexistent.png")
            #expect(texture == nil)
        }
        
        @Test
        func textureForKeyReturnsSameTextureForSubsequentRequests() throws {
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)

            let cache = TextureCache.shared

            _ = try cache.addTexture(atPath: "same.png")
            let texture1 = cache.texture(forKey: "same.png")
            let texture2 = cache.texture(forKey: "same.png")
            
            #expect(texture1 === texture2)
        }
    }

    @MainActor
    struct WeakReferenceTests {
        init() {
            Director.shared.displayScale = 1
            given(mockSDL).destroySurface(.any).willReturn()
            given(mockSDL).destroyTexture(.any).willReturn()
        }

        @Test
        func releasesTextureWhenNoStrongReferences() throws {
            let mockSurface = createMockSurface(width: 100, height: 100)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)

            let cache = TextureCache.shared

            // Set texture and let it go out of scope
            do {
                let _ = try cache.addTexture(atPath: "weak_test.png")
            } // texture is deallocated here, should destroy surface
            
            // Surface should have been destroyed when texture was deallocated
            verify(mockSDL).destroySurface(.value(mockSurface)).called(1)
        }
        
        @Test
        func createsNewTextureAfterWeakReferenceIsNil() throws {
            let mockSurface = createMockSurface(width: 100, height: 100)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)

            let cache = TextureCache.shared
            
            // Create first texture and release it
            do {
                let _ = try cache.addTexture(atPath: "lifecycle.png")
            }
            
            // Add texture again - should create new instance
            let _ = try cache.addTexture(atPath: "lifecycle.png")
            
            // Should have loaded the image twice (once for each texture instance)
            verify(mockSDL).loadImage(at: .value("lifecycle.png")).called(2)
        }
    }


    @MainActor
    struct CacheManagementTests {
        init() {
            Director.shared.displayScale = 1
            given(mockSDL).destroySurface(.any).willReturn()
            given(mockSDL).destroyTexture(.any).willReturn()
        }

        @Test
        func removeTextureRemovesFromCache() throws {
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)

            let cache = TextureCache.shared

            try cache.addTexture(atPath: "remove_test.png")
            cache.removeTexture(forKey: "remove_test.png")
            let texture2 = cache.texture(forKey: "remove_test.png")
            
            // Should return nil after removal
            #expect(texture2 == nil)
        }
        
        @Test
        func removeAllTexturesClearsCache() throws {
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)

            let cache = TextureCache.shared

            try cache.addTexture(atPath: "clear1.png")
            try cache.addTexture(atPath: "clear2.png")

            cache.removeAllTextures()
            
            let newTexture1 = cache.texture(forKey: "clear1.png")
            let newTexture2 = cache.texture(forKey: "clear2.png")
            
            // Should return nil after clearing
            #expect(newTexture1 == nil)
            #expect(newTexture2 == nil)
        }
        
        @Test
        func removeTextureDoesNotAffectOtherTextures() throws {
            let mockSurface = createMockSurface(width: 32, height: 32)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)

            let cache = TextureCache.shared

            let texture1 = try cache.addTexture(atPath: "keep1.png")
            try cache.addTexture(atPath: "remove2.png")

            cache.removeTexture(forKey: "remove2.png")
            
            let sameTexture1 = cache.texture(forKey: "keep1.png")
            let removedTexture2 = cache.texture(forKey: "remove2.png")
            
            // First texture should remain the same, second should be nil
            #expect(texture1 === sameTexture1)
            #expect(removedTexture2 == nil)
        }
    }

    @MainActor
    struct InvalidImageTests {
        @Test
        func throwsAnErrorWithThePath() {
            Director.shared.displayScale = 1
            given(mockSDL).loadImage(at: .any).willThrow(SDLError(message: "Unsupported image format"))

            let error = #expect(throws: AssetError.self) { try TextureCache.shared.addTexture(atPath: "bad.png") }
            #expect(error?.description == "bad.png: SDL failed: Unsupported image format")
            #expect(TextureCache.shared.texture(forKey: "bad.png") == nil)
            #expect(throws: AssetError.self) { try SpriteNode(textureAtPath: "bad.png") }
        }
    }
}
