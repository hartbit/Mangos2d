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
        func failsForWrongApp() async throws {
            await #expect(processExitsWith: .failure) {
                let invalidData = """
                    {
                        "meta": {
                            "app": "SomeOtherApp",
                            "version": "1.0",
                            "image": "test.png"
                        },
                        "frames": {}
                    }
                    """.data(using: .utf8)!

                let mockSDL = MockSDL()
                given(mockSDL).loadFile(at: .any).willReturn(invalidData)
                sdl = mockSDL

                _ = TextureAtlas(path: "/test/invalid.json")
            }
        }
        
        @Test
        func failsForWrongVersion() async throws {
            await #expect(processExitsWith: .failure) {
                let invalidData = """
                    {
                        "meta": {
                            "app": "https://www.codeandweb.com/texturepacker",
                            "version": "2.0",
                            "image": "test.png"
                        },
                        "frames": {}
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
            given(mockSDL).loadFile(at: .any).willReturn(validAtlasData)
            sdl = mockSDL

            let _ = TextureAtlas(path: "/test/atlas.json")

            verify(mockSDL).loadFile(at: .value("/test/atlas.json")).called(1)
        }

        @Test
        func constructsCorrectImagePath() throws {
            let atlasData = """
                {
                    "meta": {
                        "app": "https://www.codeandweb.com/texturepacker",
                        "version": "1.0",
                        "image": "sprites.png"
                    },
                    "frames": {}
                }
                """.data(using: .utf8)!

            let mockSDL = MockSDL()
            let mockSurface = createMockSurface(width: 100, height: 100)
            given(mockSDL).loadFile(at: .any).willReturn(atlasData)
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
            let atlasData = """
                {
                    "meta": {
                        "app": "https://www.codeandweb.com/texturepacker",
                        "version": "1.0",
                        "image": "images/game-atlas.png"
                    },
                    "frames": {}
                }
                """

            let mockSDL = MockSDL()
            given(mockSDL).loadFile(at: .any).willReturn(atlasData.data(using: .utf8)!)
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
            given(mockSDL).loadFile(at: .any).willReturn(validAtlasData)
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

// MARK: - Test Helpers

private let validAtlasData = """
    {
        "meta": {
            "app": "https://www.codeandweb.com/texturepacker",
            "version": "1.0",
            "image": "test-atlas.png"
        },
        "frames": {
            "some-frame": {
                "sourceSize": {"w": 32, "h": 32},
                "frame": {"x": 0, "y": 0, "w": 32, "h": 32},
                "rotated": false,
                "trimmed": false,
                "spriteSourceSize": {"x": 0, "y": 0, "w": 32, "h": 32}
            }
        }
    }
    """.data(using: .utf8)!
