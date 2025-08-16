import Testing
import Foundation
import SDL
import Mockable
@testable import Mangos2d

struct TextureAtlasTests {
    struct InitializationTests {
        @Test
        func failsWhenJSONIsInvalid() async throws {
            await #expect(processExitsWith: .failure) {
                let invalidJSON = "{ invalid json content"

                let mockSDL = MockSDL()
                given(mockSDL).loadFile(at: .any).willReturn(invalidJSON.data(using: .utf8)!)
                sdl = mockSDL

                _ = TextureAtlas(path: "/test/invalid.json")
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

                _ = TextureAtlas(path: "/test/invalid.json")
            }
        }

        @Test
        func initializesWithValidAtlasFile() throws {
            let mockSDL = MockSDL()
            given(mockSDL).loadFile(at: .any).willReturn(createMockAtlasData(frameNames: ["some-frame"], imageName: "test-atlas.png"))
            sdl = mockSDL

            let _ = TextureAtlas(path: "/test/atlas.json")

            verify(mockSDL).loadFile(at: .value("/test/atlas.json")).called(1)
        }

        @Test
        func constructsCorrectImagePath() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 100, height: 100)
            given(mockSDL).loadFile(at: .any).willReturn(createMockAtlasData(frameNames: [], imageName: "sprites.png"))
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            sdl = mockSDL

            let atlas = TextureAtlas(path: "path/to/atlas.json")
            atlas.preload()

            // Verify the image was loaded from the correct relative path
            verify(mockSDL).loadImage(at: .value("path/to/sprites.png")).called(1)
        }
        
        @Test
        func handlesImagePathInSubdirectory() throws {
            let mockSDL = MockSDL()
            given(mockSDL).loadFile(at: .any).willReturn(createMockAtlasData(frameNames: [], imageName: "images/game-atlas.png"))
            let mockSurface = createMockSurface(width: 200, height: 200)
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            sdl = mockSDL

            let atlas = TextureAtlas(path: "assets/atlas.json")
            atlas.preload()

            verify(mockSDL).loadImage(at: .value("assets/images/game-atlas.png")).called(1)
        }
    }

    struct PreloadTests {
        @Test
        func preloadCanBeCalledMultipleTimes() throws {
            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 300, height: 300)
            given(mockSDL).loadFile(at: .any).willReturn(createMockAtlasData(frameNames: ["some-frame"], imageName: "test-atlas.png"))
            given(mockSDL).loadImage(at: .any).willReturn(mockSurface)
            given(mockSDL).destroy(surface: .any).willReturn()
            sdl = mockSDL

            let atlas = TextureAtlas(path: "/test/atlas.json")
            
            // Multiple preload calls should be safe
            atlas.preload()
            atlas.preload()
            atlas.preload()
            
            // Image should only be loaded once (texture handles deduplication)
            verify(mockSDL).loadImage(at: .any).called(1)
        }
    }
}

