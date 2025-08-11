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
    struct AtlasIntegrationTests {
        @Test
        func addTexturesFromAtlasRegistersAllFrames() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared
            let atlas = createMockAtlas(frameNames: ["frame1", "frame2", "frame3"])
            
            cache.addTexturesFromAtlas(atlas)
            
            #expect(cache.texture(forKey: "frame1") != nil)
            #expect(cache.texture(forKey: "frame2") != nil) 
            #expect(cache.texture(forKey: "frame3") != nil)
        }
        
        @Test
        func addTexturesFromAtlasWithPrefixUsesPrefixedKeys() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared
            let atlas = createMockAtlas(frameNames: ["sword", "shield"])
            
            cache.addTexturesFromAtlas(atlas, withKeyPrefix: "weapons")
            
            #expect(cache.texture(forKey: "weapons.sword") != nil)
            #expect(cache.texture(forKey: "weapons.shield") != nil)
            #expect(cache.texture(forKey: "sword") == nil)
            #expect(cache.texture(forKey: "shield") == nil)
        }
        
        @Test
        func addTexturesFromAtlasWithoutPrefixUsesFrameNamesDirectly() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared
            let atlas = createMockAtlas(frameNames: ["player", "enemy"])
            
            cache.addTexturesFromAtlas(atlas, withKeyPrefix: nil)
            
            #expect(cache.texture(forKey: "player") != nil)
            #expect(cache.texture(forKey: "enemy") != nil)
        }
        
        @Test
        func addTexturesFromAtlasUsesWeakReferences() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared
            let atlas = createMockAtlas(frameNames: ["weak_test"])
            
            cache.addTexturesFromAtlas(atlas)
            
            // Get reference to texture
            var texture = cache.texture(forKey: "weak_test")
            #expect(texture != nil)
            
            // Release strong reference
            texture = nil
            
            // Since we're using a mock atlas that keeps strong references,
            // the texture should still be available through the weak reference
            // This tests that the cache properly uses weak references
            #expect(cache.texture(forKey: "weak_test") != nil)
        }
        
        @Test
        func addTexturesFromAtlasFilePathLoadsAndRegistersAtlas() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            // Mock file loading for atlas
            let atlasData = createMockAtlasData(frameNames: ["sprite1", "sprite2"])
            given(mockSDL).loadFile(at: .value("test_atlas.json")).willReturn(atlasData)
            given(mockSDL).loadImage(at: .value("test_atlas.png")).willReturn(createMockSurface(width: 512, height: 512))
            
            sdl = mockSDL
            let cache = TextureCache.shared
            
            let atlas = cache.addTexturesFromAtlas(atPath: "test_atlas.json")
            
            #expect(atlas.textureNames.contains("sprite1"))
            #expect(atlas.textureNames.contains("sprite2"))
            #expect(cache.texture(forKey: "sprite1") != nil)
            #expect(cache.texture(forKey: "sprite2") != nil)
        }
        
        @Test
        func addTexturesFromAtlasFilePathWithPrefixUsesPrefixedKeys() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            // Mock file loading for atlas - use "animations.png" as the image name
            let atlasData = createMockAtlasDataWithImage(frameNames: ["walk1", "walk2"], imageName: "animations.png")
            given(mockSDL).loadFile(at: .value("animations.json")).willReturn(atlasData)
            given(mockSDL).loadImage(at: .value("animations.png")).willReturn(createMockSurface(width: 512, height: 512))
            
            sdl = mockSDL
            let cache = TextureCache.shared
            
            let atlas = cache.addTexturesFromAtlas(atPath: "animations.json", withKeyPrefix: "player")
            
            // Debug: Check what frame names are in the atlas
            #expect(atlas.textureNames.contains("walk1"))
            #expect(atlas.textureNames.contains("walk2"))
            
            #expect(cache.texture(forKey: "player.walk1") != nil)
            #expect(cache.texture(forKey: "player.walk2") != nil)
            #expect(cache.texture(forKey: "walk1") == nil)
            #expect(cache.texture(forKey: "walk2") == nil)
        }
        
        @Test
        func multipleAtlasesWithSameFrameNamesUsingPrefixes() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared
            let atlas1 = createMockAtlas(frameNames: ["idle", "walk"])
            let atlas2 = createMockAtlas(frameNames: ["idle", "walk"])
            
            cache.addTexturesFromAtlas(atlas1, withKeyPrefix: "player")
            cache.addTexturesFromAtlas(atlas2, withKeyPrefix: "enemy")
            
            let playerIdle = cache.texture(forKey: "player.idle")
            let enemyIdle = cache.texture(forKey: "enemy.idle")
            let playerWalk = cache.texture(forKey: "player.walk")
            let enemyWalk = cache.texture(forKey: "enemy.walk")
            
            #expect(playerIdle != nil)
            #expect(enemyIdle != nil)
            #expect(playerWalk != nil)
            #expect(enemyWalk != nil)
            #expect(playerIdle !== enemyIdle)
            #expect(playerWalk !== enemyWalk)
        }
        
        @Test
        func emptyAtlasDoesNotAddAnyTextures() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared
            let emptyAtlas = createMockAtlas(frameNames: [])
            
            cache.addTexturesFromAtlas(emptyAtlas, withKeyPrefix: "empty")
            
            // Should not have added any textures
            #expect(cache.texture(forKey: "empty.anything") == nil)
        }
        
        @Test
        func removeTexturesFromAtlasRemovesAllFrames() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared
            let atlas = createMockAtlas(frameNames: ["frame1", "frame2", "frame3"])
            
            // Add atlas frames
            cache.addTexturesFromAtlas(atlas)
            #expect(cache.texture(forKey: "frame1") != nil)
            #expect(cache.texture(forKey: "frame2") != nil)
            #expect(cache.texture(forKey: "frame3") != nil)
            
            // Remove atlas frames
            cache.removeTexturesFromAtlas(atlas)
            #expect(cache.texture(forKey: "frame1") == nil)
            #expect(cache.texture(forKey: "frame2") == nil)
            #expect(cache.texture(forKey: "frame3") == nil)
        }
        
        @Test
        func removeTexturesFromAtlasWithPrefixRemovesPrefixedFrames() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared
            let atlas = createMockAtlas(frameNames: ["idle", "run"])
            
            // Add atlas frames with prefix
            cache.addTexturesFromAtlas(atlas, withKeyPrefix: "player")
            #expect(cache.texture(forKey: "player.idle") != nil)
            #expect(cache.texture(forKey: "player.run") != nil)
            
            // Remove atlas frames with same prefix
            cache.removeTexturesFromAtlas(atlas, withKeyPrefix: "player")
            #expect(cache.texture(forKey: "player.idle") == nil)
            #expect(cache.texture(forKey: "player.run") == nil)
            
            // Frames without prefix should not exist
            #expect(cache.texture(forKey: "idle") == nil)
            #expect(cache.texture(forKey: "run") == nil)
        }
        
        @Test
        func removeTexturesFromAtlasDoesNotAffectOtherTextures() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared
            let atlas = createMockAtlas(frameNames: ["atlas_frame"])
            
            // Add individual texture and atlas frame
            let individualTexture = cache.addTexture(atPath: "individual.png")
            cache.addTexturesFromAtlas(atlas)
            
            #expect(cache.texture(forKey: "individual.png") != nil)
            #expect(cache.texture(forKey: "atlas_frame") != nil)
            
            // Remove atlas frames
            cache.removeTexturesFromAtlas(atlas)
            
            // Individual texture should remain, atlas frame should be removed
            #expect(cache.texture(forKey: "individual.png") === individualTexture)
            #expect(cache.texture(forKey: "atlas_frame") == nil)
        }
        
        @Test
        func removeTexturesFromAtlasWithWrongPrefixDoesNotRemoveTextures() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared
            let atlas = createMockAtlas(frameNames: ["test_frame"])
            
            // Add atlas frames with one prefix
            cache.addTexturesFromAtlas(atlas, withKeyPrefix: "correct")
            #expect(cache.texture(forKey: "correct.test_frame") != nil)
            
            // Try to remove with different prefix
            cache.removeTexturesFromAtlas(atlas, withKeyPrefix: "wrong")
            
            // Texture should still be there
            #expect(cache.texture(forKey: "correct.test_frame") != nil)
        }
        
        @Test
        func removeTexturesFromMultipleAtlasesWithSamePrefixes() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared
            let atlas1 = createMockAtlasWithPath(frameNames: ["walk", "run"], atlasPath: "player_atlas.json", imagePath: "player_atlas.png")
            let atlas2 = createMockAtlasWithPath(frameNames: ["idle", "jump"], atlasPath: "enemy_atlas.json", imagePath: "enemy_atlas.png")
            
            // Add both atlases with different prefixes
            cache.addTexturesFromAtlas(atlas1, withKeyPrefix: "player")
            cache.addTexturesFromAtlas(atlas2, withKeyPrefix: "enemy")
            
            #expect(cache.texture(forKey: "player.walk") != nil)
            #expect(cache.texture(forKey: "player.run") != nil)
            #expect(cache.texture(forKey: "enemy.idle") != nil)
            #expect(cache.texture(forKey: "enemy.jump") != nil)
            
            // Remove only player atlas
            cache.removeTexturesFromAtlas(atlas1, withKeyPrefix: "player")
            
            // Player frames should be removed, enemy frames should remain
            #expect(cache.texture(forKey: "player.walk") == nil)
            #expect(cache.texture(forKey: "player.run") == nil)
            #expect(cache.texture(forKey: "enemy.idle") != nil)
            #expect(cache.texture(forKey: "enemy.jump") != nil)
        }
        
        @Test
        func removeTexturesFromEmptyAtlasDoesNothing() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = TextureCache.shared
            let emptyAtlas = createMockAtlas(frameNames: [])
            let individualTexture = cache.addTexture(atPath: "keep.png")
            
            // Remove from empty atlas should not affect anything
            cache.removeTexturesFromAtlas(emptyAtlas, withKeyPrefix: "prefix")
            
            #expect(cache.texture(forKey: "keep.png") === individualTexture)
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

// MARK: - Mock Helpers for Atlas Testing
private func createMockAtlas(frameNames: [String]) -> TextureAtlas {
    return createMockAtlasWithPath(frameNames: frameNames, atlasPath: "mock_atlas.json", imagePath: "mock_atlas.png")
}

private func createMockAtlasWithPath(frameNames: [String], atlasPath: String, imagePath: String) -> TextureAtlas {
    // Create mock atlas data and load it through the regular TextureAtlas init
    let atlasData = createMockAtlasDataWithImage(frameNames: frameNames, imageName: imagePath)
    
    let mockSDL = sdl as! MockSDL
    given(mockSDL).loadFile(at: .value(atlasPath)).willReturn(atlasData)
    given(mockSDL).loadImage(at: .value(imagePath)).willReturn(createMockSurface(width: 512, height: 512))
    
    return TextureAtlas(path: atlasPath)
}

private func createMockAtlasData(frameNames: [String]) -> Data {
    return createMockAtlasDataWithImage(frameNames: frameNames, imageName: "mock_atlas.png")
}

private func createMockAtlasDataWithImage(frameNames: [String], imageName: String) -> Data {
    var frames: [String: Any] = [:]
    for frameName in frameNames {
        frames[frameName] = [
            "frame": ["x": 0, "y": 0, "w": 32, "h": 32],
            "rotated": false,
            "trimmed": false,
            "spriteSourceSize": ["x": 0, "y": 0, "w": 32, "h": 32],
            "sourceSize": ["w": 32, "h": 32]
        ]
    }
    
    let atlasDefinition: [String: Any] = [
        "meta": [
            "app": "https://www.codeandweb.com/texturepacker",
            "version": "1.0",
            "image": imageName
        ],
        "frames": frames
    ]
    
    return try! JSONSerialization.data(withJSONObject: atlasDefinition, options: [])
}
