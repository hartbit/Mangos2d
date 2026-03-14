import Testing
import Foundation
import SDL
import Mockable
@testable import Mangos2d

@Suite(.mockingSDL)
@MainActor
struct AssetPathResolverTests {
    @Test
    func returnsAt2xPathWhenDisplayScaleIs2() {
        Director.shared.displayScale = 2
        given(mockSDL).getPathInfo(at: .value("sprites@2x.png")).willReturn(SDL_PathInfo())

        let result = resolveAssetPath("sprites.png")

        #expect(result.path == "sprites@2x.png")
        #expect(result.scaleFactor == 2)
    }

    @Test
    func returnsAt3xPathWhenDisplayScaleIs3() {
        Director.shared.displayScale = 3
        given(mockSDL).getPathInfo(at: .value("sprites@3x.png")).willReturn(SDL_PathInfo())

        let result = resolveAssetPath("sprites.png")

        #expect(result.path == "sprites@3x.png")
        #expect(result.scaleFactor == 3)
    }

    @Test
    func fallsBackFromAt3xToAt2x() {
        Director.shared.displayScale = 3
        given(mockSDL).getPathInfo(at: .value("sprites@3x.png")).willReturn(nil)
        given(mockSDL).getPathInfo(at: .value("sprites@2x.png")).willReturn(SDL_PathInfo())

        let result = resolveAssetPath("sprites.png")

        #expect(result.path == "sprites@2x.png")
        #expect(result.scaleFactor == 2)
    }

    @Test
    func fallsBackToBaseWhenNoVariantsExist() {
        Director.shared.displayScale = 2
        given(mockSDL).getPathInfo(at: .value("sprites@2x.png")).willReturn(nil)

        let result = resolveAssetPath("sprites.png")

        #expect(result.path == "sprites.png")
        #expect(result.scaleFactor == 1)
    }

    @Test
    func returnsBasePathWhenDisplayScaleIs1() {
        Director.shared.displayScale = 1

        let result = resolveAssetPath("sprites.png")

        #expect(result.path == "sprites.png")
        #expect(result.scaleFactor == 1)
    }

    @Test
    func handlesPathsWithoutExtension() {
        Director.shared.displayScale = 2

        let result = resolveAssetPath("sprites")

        #expect(result.path == "sprites")
        #expect(result.scaleFactor == 1)
    }

    @Test
    func handlesPathsWithDirectory() {
        Director.shared.displayScale = 2
        given(mockSDL).getPathInfo(at: .value("assets/images/sprites@2x.png")).willReturn(SDL_PathInfo())

        let result = resolveAssetPath("assets/images/sprites.png")

        #expect(result.path == "assets/images/sprites@2x.png")
        #expect(result.scaleFactor == 2)
    }

    @Test
    func handlesJsonExtension() {
        Director.shared.displayScale = 2
        given(mockSDL).getPathInfo(at: .value("Game-High@2x.json")).willReturn(SDL_PathInfo())

        let result = resolveAssetPath("Game-High.json")

        #expect(result.path == "Game-High@2x.json")
        #expect(result.scaleFactor == 2)
    }
}
