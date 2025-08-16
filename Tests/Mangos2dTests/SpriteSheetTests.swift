import Testing
import Foundation
import SDL
import Mockable
@testable import Mangos2d

struct SpriteSheetTests {
    struct InitializationTests {
        @Test
        func failsWhenJSONIsInvalid() async throws {
            await #expect(processExitsWith: .failure) {
                let invalidJSON = "{ invalid json content"

                let mockSDL = MockSDL()
                given(mockSDL).loadFile(at: .any).willReturn(invalidJSON.data(using: .utf8)!)
                sdl = mockSDL

                _ = SpriteSheet(path: "/test/invalid.json")
            }
        }
        
        @Test
        func failsForWrongVersion() async throws {
            await #expect(processExitsWith: .failure) {
                let invalidData = """
                    {
                        "version": 2,
                        "metadata": {
                            "image": "test.png",
                            "scale": "1",
                            "hash": "test"
                        },
                        "sprites": {}
                    }
                    """.data(using: .utf8)!

                let mockSDL = MockSDL()
                given(mockSDL).loadFile(at: .any).willReturn(invalidData)
                sdl = mockSDL

                _ = SpriteSheet(path: "/test/invalid.json")
            }
        }

        @Test
        func initializesWithValidAtlasFile() throws {
            let mockSDL = MockSDL()
            given(mockSDL).loadFile(at: .any).willReturn(createMockSpriteSheetData(frameNames: ["some-frame"], imageName: "test-atlas.png"))
            sdl = mockSDL

            let _ = SpriteSheet(path: "/test/atlas.json")

            verify(mockSDL).loadFile(at: .value("/test/atlas.json")).called(1)
        }

        @Test
        func constructsCorrectImagePath() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 100, height: 100)
            given(mockSDL).loadFile(at: .any).willReturn(createMockSpriteSheetData(frameNames: [], imageName: "sprites.png"))
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            sdl = mockSDL

            let atlas = SpriteSheet(path: "path/to/atlas.json")
            atlas.preload()

            // Verify the image was loaded from the correct relative path
            verify(mockSDL).loadImage(at: .value("path/to/sprites.png")).called(1)
        }
        
        @Test
        func handlesImagePathInSubdirectory() throws {
            let mockSDL = MockSDL()
            given(mockSDL).loadFile(at: .any).willReturn(createMockSpriteSheetData(frameNames: [], imageName: "images/game-atlas.png"))
            let mockSurface = createMockSurface(width: 200, height: 200)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            sdl = mockSDL

            let atlas = SpriteSheet(path: "assets/atlas.json")
            atlas.preload()

            verify(mockSDL).loadImage(at: .value("assets/images/game-atlas.png")).called(1)
        }
        
        @Test
        func passesOriginalFrameDimensionsToTextureWhenRotated() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 512, height: 512)
            
            // Create atlas data with a rotated frame that has 48x64 dimensions in the atlas
            let atlasData = createMockSpriteSheetData(
                frameNames: ["rotated_sprite"],
                imageName: "atlas.png",
                frameSize: (width: 48, height: 64), // Frame dimensions as stored in atlas
                originalSize: (width: 64, height: 48), // Original sprite dimensions
                rotated: true
            )
            
            given(mockSDL).loadFile(at: .value("/test/atlas.json")).willReturn(atlasData)
            given(mockSDL).loadImage(at: .value("/test/atlas.png")).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            sdl = mockSDL

            let atlas = SpriteSheet(path: "/test/atlas.json")
            let texture = atlas.textureNamed("rotated_sprite")
            
            // The frame should maintain the original dimensions from the atlas definition (48x64)
            // NOT swap them to (64x48) even though rotated=true
            #expect(texture.frame?.width.isApproximatelyEqual(to: 48) ?? false)
            #expect(texture.frame?.height.isApproximatelyEqual(to: 64) ?? false)
            #expect(texture.frame?.x.isApproximatelyEqual(to: 0) ?? false)
            #expect(texture.frame?.y.isApproximatelyEqual(to: 0) ?? false)
        }
    }

    struct PreloadTests {
        @Test
        func preloadCanBeCalledMultipleTimes() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 300, height: 300)
            given(mockSDL).loadFile(at: .any).willReturn(createMockSpriteSheetData(frameNames: ["some-frame"], imageName: "test-atlas.png"))
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            sdl = mockSDL

            let atlas = SpriteSheet(path: "/test/atlas.json")
            
            // Multiple preload calls should be safe
            atlas.preload()
            atlas.preload()
            atlas.preload()
            
            // Image should only be loaded once (texture handles deduplication)
            verify(mockSDL).loadImage(at: .any).called(1)
        }
    }
}

