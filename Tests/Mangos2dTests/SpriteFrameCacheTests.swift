import Testing
import Foundation
import SDL
import Mockable
@testable import Mangos2d

@Suite(.mockingSDL)
struct SpriteFrameCacheTests {
    @MainActor
    struct BasicOperationsTests {
        init() {
            given(mockSDL).destroySurface(.any).willReturn()
            given(mockSDL).destroyTexture(.any).willReturn()
        }

        @Test
        func addSpriteFrameAndRetrieveByKey() throws {
            let cache = SpriteFrameCache.shared
            
            let texture = createMockTexture()
            let spriteFrame = SpriteFrame(
                texture: texture,
                frame: Rect(x: 0, y: 0, width: 32, height: 32),
                rotated: false,
                offset: .zero,
                originalSize: Size(width: 32, height: 32)
            )
            
            cache.addSpriteFrame(spriteFrame, withName: "test_frame")

            let retrievedFrame = cache.spriteFrame(named: "test_frame")
            #expect(retrievedFrame != nil)
            #expect(retrievedFrame?.frame.width.isApproximatelyEqual(to: 32) ?? false)
            #expect(retrievedFrame?.frame.height.isApproximatelyEqual(to: 32) ?? false)
        }
        
        @Test
        func spriteFrameForKeyReturnsNilWhenNotFound() throws {
            let cache = SpriteFrameCache.shared
            
            let spriteFrame = cache.spriteFrame(named: "nonexistent")
            #expect(spriteFrame == nil)
        }
        
        @Test
        func removeSpriteFrameRemovesFromCache() throws {
            let cache = SpriteFrameCache.shared
            
            let texture = createMockTexture()
            let spriteFrame = SpriteFrame(
                texture: texture,
                frame: Rect(x: 10, y: 20, width: 64, height: 48),
                rotated: false,
                offset: .zero,
                originalSize: Size(width: 64, height: 48)
            )
            
            cache.addSpriteFrame(spriteFrame, withName: "remove_test")
            #expect(cache.spriteFrame(named: "remove_test") != nil)

            cache.removeSpriteFrame(named: "remove_test")
            #expect(cache.spriteFrame(named: "remove_test") == nil)
        }
        
        @Test
        func removeAllSpriteFramesClearsCache() throws {
            let cache = SpriteFrameCache.shared
            
            let texture1 = createMockTexture()
            let texture2 = createMockTexture()
            let spriteFrame1 = SpriteFrame(
                texture: texture1,
                frame: Rect(x: 0, y: 0, width: 32, height: 32),
                rotated: false,
                offset: .zero,
                originalSize: Size(width: 32, height: 32)
            )
            let spriteFrame2 = SpriteFrame(
                texture: texture2,
                frame: Rect(x: 0, y: 0, width: 48, height: 48),
                rotated: false,
                offset: .zero,
                originalSize: Size(width: 48, height: 48)
            )
            
            cache.addSpriteFrame(spriteFrame1, withName: "clear1")
            cache.addSpriteFrame(spriteFrame2, withName: "clear2")

            cache.removeAllSpriteFrames()
            
            #expect(cache.spriteFrame(named: "clear1") == nil)
            #expect(cache.spriteFrame(named: "clear2") == nil)
        }
    }
    
    @MainActor
    struct SpriteSheetLoadingTests {
        init() {
            Director.shared.displayScale = 1
            given(mockSDL).destroySurface(.any).willReturn()
            stubExistingImages()
        }

        @Test
        func addSpriteFramesFromSheetAtPathLoadsAndRegistersFrames() throws {
            given(mockSDL).loadFile(at: .value("test_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: ["sprite1", "sprite2"], imageName: "test_sheet.png"))

            let cache = SpriteFrameCache.shared
            
            try cache.addSpriteFrames(fromSheetAtPath: "test_sheet.json")
            
            #expect(cache.spriteFrame(named: "sprite1") != nil)
            #expect(cache.spriteFrame(named: "sprite2") != nil)
        }
        
        @Test
        func addSpriteFramesFromSheetAtPathSkipsIfAlreadyLoaded() throws {
            given(mockSDL).loadFile(at: .value("cached_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: ["frame1"], imageName: "cached_sheet.png"))

            let cache = SpriteFrameCache.shared
            
            // First load
            try cache.addSpriteFrames(fromSheetAtPath: "cached_sheet.json")
            
            // Second load should be skipped (no additional file loading)
            try cache.addSpriteFrames(fromSheetAtPath: "cached_sheet.json")

            verify(mockSDL).loadFile(at: .value("cached_sheet.json")).called(1)
            #expect(cache.spriteFrame(named: "frame1") != nil)
        }
        
        @Test
        func addSpriteFramesFromSheetAtPathWithForceReloadsSheetAndOverwritesManualFrames() throws {
            given(mockSDL).loadFile(at: .value("force_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: ["conflicting_frame"], imageName: "force_sheet.png"))

            let cache = SpriteFrameCache.shared
            
            // First load
            try cache.addSpriteFrames(fromSheetAtPath: "force_sheet.json")
            #expect(cache.spriteFrame(named: "conflicting_frame")?.frame.width.isApproximatelyEqual(to: 32) ?? false)
            
            // Add individual frame with same name (overwrites sheet frame)
            let texture = createMockTexture()
            let individualSpriteFrame = SpriteFrame(
                texture: texture,
                frame: Rect(x: 0, y: 0, width: 64, height: 64),
                rotated: false,
                offset: .zero,
                originalSize: Size(width: 64, height: 64)
            )
            cache.addSpriteFrame(individualSpriteFrame, withName: "conflicting_frame")
            #expect(cache.spriteFrame(named: "conflicting_frame")?.frame.width.isApproximatelyEqual(to: 64) ?? false)
            
            // Force reload should overwrite the manually added frame
            try cache.addSpriteFrames(fromSheetAtPath: "force_sheet.json", force: true)
            
            // Verify file was loaded twice
            verify(mockSDL).loadFile(at: .value("force_sheet.json")).called(2)

            // Frame should now be back to the sheet version (32x32)
            #expect(cache.spriteFrame(named: "conflicting_frame") != nil)
            #expect(cache.spriteFrame(named: "conflicting_frame")?.frame.width.isApproximatelyEqual(to: 32) ?? false)
        }
        
        @Test
        func addSpriteFramesFromSheetAtPathHandlesEmptySheet() throws {
            given(mockSDL).loadFile(at: .value("empty_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: [], imageName: "empty_sheet.png"))

            let cache = SpriteFrameCache.shared
            
            try cache.addSpriteFrames(fromSheetAtPath: "empty_sheet.json")
            
            // Should not have added any sprite frames
            #expect(cache.spriteFrame(named: "anything") == nil)
        }
        
        @Test
        func removeSpriteFramesFromSheetAtPathRemovesAllFrames() throws {
            given(mockSDL).loadFile(at: .value("remove_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: ["frame1", "frame2", "frame3"], imageName: "remove_sheet.png"))

            let cache = SpriteFrameCache.shared
            
            // Add sprite sheet frames
            try cache.addSpriteFrames(fromSheetAtPath: "remove_sheet.json")
            #expect(cache.spriteFrame(named: "frame1") != nil)
            #expect(cache.spriteFrame(named: "frame2") != nil)
            #expect(cache.spriteFrame(named: "frame3") != nil)

            // Remove sprite sheet frames
            cache.removeSpriteFrames(fromSheetAtPath: "remove_sheet.json")
            #expect(cache.spriteFrame(named: "frame1") == nil)
            #expect(cache.spriteFrame(named: "frame2") == nil)
            #expect(cache.spriteFrame(named: "frame3") == nil)
        }
        
        @Test
        func removeSpriteFramesFromSheetAtPathDoesNotAffectOtherFrames() throws {
            given(mockSDL).loadFile(at: .value("mixed_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: ["sheet_frame"], imageName: "mixed_sheet.png"))

            let cache = SpriteFrameCache.shared
            
            // Add individual sprite frame and sheet frame
            let texture = createMockTexture()
            let individualSpriteFrame = SpriteFrame(
                texture: texture,
                frame: Rect(x: 0, y: 0, width: 32, height: 32),
                rotated: false,
                offset: .zero,
                originalSize: Size(width: 32, height: 32)
            )
            cache.addSpriteFrame(individualSpriteFrame, withName: "individual")
            try cache.addSpriteFrames(fromSheetAtPath: "mixed_sheet.json")
            
            #expect(cache.spriteFrame(named: "individual") != nil)
            #expect(cache.spriteFrame(named: "sheet_frame") != nil)

            // Remove sheet frames
            cache.removeSpriteFrames(fromSheetAtPath: "mixed_sheet.json")
            
            // Individual sprite frame should remain, sheet frame should be removed
            #expect(cache.spriteFrame(named: "individual") != nil)
            #expect(cache.spriteFrame(named: "sheet_frame") == nil)
        }
        
        @Test
        func removeSpriteFramesFromSheetAtPathWithAllParameterRemovesFramesWithSameNames() throws {
            given(mockSDL).loadFile(at: .value("conflict_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: ["shared_name"], imageName: "conflict_sheet.png"))

            let cache = SpriteFrameCache.shared
            
            // Add sheet frame
            try cache.addSpriteFrames(fromSheetAtPath: "conflict_sheet.json")
            
            // Add individual frame with same name (overwrites sheet frame)
            let texture = createMockTexture()
            let individualSpriteFrame = SpriteFrame(
                texture: texture,
                frame: Rect(x: 0, y: 0, width: 64, height: 64),
                rotated: false,
                offset: .zero,
                originalSize: Size(width: 64, height: 64)
            )
            cache.addSpriteFrame(individualSpriteFrame, withName: "shared_name")
            
            #expect(cache.spriteFrame(named: "shared_name") != nil)
            #expect(cache.spriteFrame(named: "shared_name")?.frame.width.isApproximatelyEqual(to: 64) ?? false)

            // Remove with all=true should remove the individually added frame too
            cache.removeSpriteFrames(fromSheetAtPath: "conflict_sheet.json", all: true)
            
            #expect(cache.spriteFrame(named: "shared_name") == nil)
        }
        
        @Test
        func loadsAt2xSheetWhenAvailable() throws {
            Director.shared.displayScale = 2
            given(mockSDL).getPathInfo(at: .value("retina_sheet@2x.json")).willReturn(SDL_PathInfo())
            given(mockSDL).loadFile(at: .value("retina_sheet@2x.json")).willReturn(
                createMockSpriteSheetData(
                    frameNames: ["retina_sprite1"],
                    imageName: "retina_sheet@2x.png",
                    frameSize: (64, 64),
                    originalSize: (64, 64)
                )
            )

            let cache = SpriteFrameCache.shared
            try cache.addSpriteFrames(fromSheetAtPath: "retina_sheet.json")

            let frame = cache.spriteFrame(named: "retina_sprite1")
            #expect(frame != nil)
            #expect(frame?.contentScaleFactor == 2)
            // originalSize should be halved to logical points
            #expect(frame?.originalSize.width.isApproximatelyEqual(to: 32) ?? false)
            #expect(frame?.originalSize.height.isApproximatelyEqual(to: 32) ?? false)
            // frame stays in pixel coordinates
            #expect(frame?.frame.width.isApproximatelyEqual(to: 64) ?? false)
            #expect(frame?.frame.height.isApproximatelyEqual(to: 64) ?? false)
        }

        @Test
        func fallsBackToBaseSheetWhenNoAt2xExists() throws {
            Director.shared.displayScale = 2
            given(mockSDL).getPathInfo(at: .value("fallback_sheet@2x.json")).willReturn(nil)
            given(mockSDL).loadFile(at: .value("fallback_sheet.json")).willReturn(
                createMockSpriteSheetData(
                    frameNames: ["fallback_sprite1"],
                    imageName: "fallback_sheet.png",
                    frameSize: (32, 32)
                )
            )

            let cache = SpriteFrameCache.shared
            try cache.addSpriteFrames(fromSheetAtPath: "fallback_sheet.json")

            let frame = cache.spriteFrame(named: "fallback_sprite1")
            #expect(frame != nil)
            #expect(frame?.contentScaleFactor == 1)
            #expect(frame?.originalSize.width.isApproximatelyEqual(to: 32) ?? false)
        }

        @Test
        func addSpriteFramesFromMultiPackSheetLoadsAllParts() throws {
            given(mockSDL).loadFile(at: .value("multi_sheet-0.json")).willReturn(createMockSpriteSheetData(
                frameNames: ["part0_frame"],
                imageName: "multi_sheet-0.png",
                relatedMultiPacks: ["multi_sheet-1.json", "multi_sheet-2.json"]
            ))
            given(mockSDL).loadFile(at: .value("multi_sheet-1.json")).willReturn(createMockSpriteSheetData(frameNames: ["part1_frame"], imageName: "multi_sheet-1.png"))
            given(mockSDL).loadFile(at: .value("multi_sheet-2.json")).willReturn(createMockSpriteSheetData(frameNames: ["part2_frame"], imageName: "multi_sheet-2.png"))

            let cache = SpriteFrameCache.shared
            try cache.addSpriteFrames(fromSheetAtPath: "multi_sheet-0.json")

            // Each part's frames reference that part's texture.
            #expect(cache.spriteFrame(named: "part0_frame")?.texturePath == "multi_sheet-0.png")
            #expect(cache.spriteFrame(named: "part1_frame")?.texturePath == "multi_sheet-1.png")
            #expect(cache.spriteFrame(named: "part2_frame")?.texturePath == "multi_sheet-2.png")
        }

        @Test
        func addSpriteFramesFromMultiPackSheetResolvesPartsInSheetDirectoryAndScale() throws {
            Director.shared.displayScale = 2
            given(mockSDL).getPathInfo(at: .value("Sheets/scaled_multi-0@2x.json")).willReturn(SDL_PathInfo())
            given(mockSDL).loadFile(at: .value("Sheets/scaled_multi-0@2x.json")).willReturn(createMockSpriteSheetData(
                frameNames: ["scaled_part0_frame"],
                imageName: "scaled_multi-0@2x.png",
                relatedMultiPacks: ["scaled_multi-1@2x.json"]
            ))
            given(mockSDL).loadFile(at: .value("Sheets/scaled_multi-1@2x.json")).willReturn(createMockSpriteSheetData(
                frameNames: ["scaled_part1_frame"],
                imageName: "scaled_multi-1@2x.png"
            ))

            let cache = SpriteFrameCache.shared
            try cache.addSpriteFrames(fromSheetAtPath: "Sheets/scaled_multi-0.json")

            let frame = cache.spriteFrame(named: "scaled_part1_frame")
            #expect(frame?.texturePath == "Sheets/scaled_multi-1@2x.png")
            #expect(frame?.contentScaleFactor == 2)
        }

        @Test
        func addSpriteFramesFromMultiPackSheetSkipsIfAlreadyLoaded() throws {
            given(mockSDL).loadFile(at: .value("cached_multi-0.json")).willReturn(createMockSpriteSheetData(
                frameNames: ["cached_part0_frame"],
                imageName: "cached_multi-0.png",
                relatedMultiPacks: ["cached_multi-1.json"]
            ))
            given(mockSDL).loadFile(at: .value("cached_multi-1.json")).willReturn(createMockSpriteSheetData(frameNames: ["cached_part1_frame"], imageName: "cached_multi-1.png"))

            let cache = SpriteFrameCache.shared
            try cache.addSpriteFrames(fromSheetAtPath: "cached_multi-0.json")
            try cache.addSpriteFrames(fromSheetAtPath: "cached_multi-0.json")

            verify(mockSDL).loadFile(at: .value("cached_multi-0.json")).called(1)
            verify(mockSDL).loadFile(at: .value("cached_multi-1.json")).called(1)
        }

        @Test
        func removeSpriteFramesFromMultiPackSheetRemovesFramesOfAllParts() throws {
            given(mockSDL).loadFile(at: .value("remove_multi-0.json")).willReturn(createMockSpriteSheetData(
                frameNames: ["remove_part0_frame"],
                imageName: "remove_multi-0.png",
                relatedMultiPacks: ["remove_multi-1.json"]
            ))
            given(mockSDL).loadFile(at: .value("remove_multi-1.json")).willReturn(createMockSpriteSheetData(frameNames: ["remove_part1_frame"], imageName: "remove_multi-1.png"))

            let cache = SpriteFrameCache.shared
            try cache.addSpriteFrames(fromSheetAtPath: "remove_multi-0.json")
            #expect(cache.spriteFrame(named: "remove_part0_frame") != nil)
            #expect(cache.spriteFrame(named: "remove_part1_frame") != nil)

            cache.removeSpriteFrames(fromSheetAtPath: "remove_multi-0.json")
            #expect(cache.spriteFrame(named: "remove_part0_frame") == nil)
            #expect(cache.spriteFrame(named: "remove_part1_frame") == nil)
        }

        @Test
        func removeSpriteFrameFromMultiPackSheetPartUnloadsWholeSheet() throws {
            given(mockSDL).loadFile(at: .value("tracked_multi-0.json")).willReturn(createMockSpriteSheetData(
                frameNames: ["tracked_part0_frame"],
                imageName: "tracked_multi-0.png",
                relatedMultiPacks: ["tracked_multi-1.json"]
            ))
            given(mockSDL).loadFile(at: .value("tracked_multi-1.json")).willReturn(createMockSpriteSheetData(frameNames: ["tracked_part1_frame"], imageName: "tracked_multi-1.png"))

            let cache = SpriteFrameCache.shared
            try cache.addSpriteFrames(fromSheetAtPath: "tracked_multi-0.json")

            // Removing a frame from a related part marks the whole sheet as unloaded, so it reloads.
            cache.removeSpriteFrame(named: "tracked_part1_frame")
            try cache.addSpriteFrames(fromSheetAtPath: "tracked_multi-0.json")

            verify(mockSDL).loadFile(at: .value("tracked_multi-0.json")).called(2)
            verify(mockSDL).loadFile(at: .value("tracked_multi-1.json")).called(2)
            #expect(cache.spriteFrame(named: "tracked_part1_frame") != nil)
        }

        @Test
        func removeSpriteFrameFromSheetTrackedFrameUnloadsSheet() throws {
            given(mockSDL).loadFile(at: .value("tracked_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: ["tracked_frame"], imageName: "tracked_sheet.png"))

            let cache = SpriteFrameCache.shared
            
            // Add sheet frame
            try cache.addSpriteFrames(fromSheetAtPath: "tracked_sheet.json")
            #expect(cache.spriteFrame(named: "tracked_frame") != nil)
            
            // Remove the frame individually should mark sheet as unloaded
            cache.removeSpriteFrame(named: "tracked_frame")
            #expect(cache.spriteFrame(named: "tracked_frame") == nil)
            
            // Adding the sheet again should reload it (not skip it)
            try cache.addSpriteFrames(fromSheetAtPath: "tracked_sheet.json")
            
            // Verify file was loaded twice (once initially, once after individual removal)
            verify(mockSDL).loadFile(at: .value("tracked_sheet.json")).called(2)
            
            #expect(cache.spriteFrame(named: "tracked_frame") != nil)
        }
    }

    @MainActor
    struct InvalidSheetTests {
        private let cache = SpriteFrameCache.shared

        init() {
            Director.shared.displayScale = 1
            // The cache can hold textures from other tests.
            given(mockSDL).destroySurface(.any).willReturn()
            given(mockSDL).destroyTexture(.any).willReturn()
            cache.removeAllSpriteFrames()
        }

        @Test
        func throwsWhenSheetIsMissing() {
            given(mockSDL).loadFile(at: .any).willThrow(SDLError(message: "No such file"))

            let error = #expect(throws: AssetError.self) { try cache.addSpriteFrames(fromSheetAtPath: "Art/sheet.json") }
            #expect(error?.description == "Art/sheet.json: SDL failed: No such file")
        }

        @Test
        func throwsWhenSheetIsInvalid() {
            given(mockSDL).loadFile(at: .any).willReturn(Data("{}".utf8))

            let error = #expect(throws: AssetError.self) { try cache.addSpriteFrames(fromSheetAtPath: "Art/sheet.json") }
            #expect(error?.path == "Art/sheet.json")
        }

        @Test
        func throwsWhenImageIsMissing() {
            given(mockSDL).loadFile(at: .any).willReturn(createMockSpriteSheetData(frameNames: ["a"], imageName: "sheet.png"))
            given(mockSDL).getPathInfo(at: .any).willReturn(nil)

            let error = #expect(throws: AssetError.self) { try cache.addSpriteFrames(fromSheetAtPath: "Art/sheet.json") }
            #expect(error?.description == "Art/sheet.json: the image Art/sheet.png doesn't exist")
            #expect(cache.spriteFrame(named: "a") == nil)
        }

        @Test
        func addsNoFrameWhenARelatedSheetIsMissing() throws {
            let sheet = createMockSpriteSheetData(frameNames: ["a"], relatedMultiPacks: ["sheet-1.json"])
            given(mockSDL).loadFile(at: .value("sheet-0.json")).willReturn(sheet)
            given(mockSDL).loadFile(at: .value("sheet-1.json"))
                .willThrow(SDLError(message: "No such file"))
            given(mockSDL).loadFile(at: .value("sheet-1.json"))
                .willReturn(createMockSpriteSheetData(frameNames: ["b"]))
            stubExistingImages()

            let error = #expect(throws: AssetError.self) { try cache.addSpriteFrames(fromSheetAtPath: "sheet-0.json") }
            #expect(error?.path == "sheet-1.json")
            #expect(cache.spriteFrame(named: "a") == nil)

            // It can be loaded again after a failure.
            try cache.addSpriteFrames(fromSheetAtPath: "sheet-0.json")
            #expect(cache.spriteFrame(named: "b") != nil)
        }
    }
}
