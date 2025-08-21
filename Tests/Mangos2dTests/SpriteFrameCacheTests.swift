import Testing
import Foundation
import SDL
import Mockable
@testable import Mangos2d

struct SpriteFrameCacheTests {
    @MainActor
    struct BasicOperationsTests {
        @Test
        func addSpriteFrameAndRetrieveByKey() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = SpriteFrameCache.shared
            
            let texture = Texture(path: "test.png")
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
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = SpriteFrameCache.shared
            
            let spriteFrame = cache.spriteFrame(named: "nonexistent")
            #expect(spriteFrame == nil)
        }
        
        @Test
        func removeSpriteFrameRemovesFromCache() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = SpriteFrameCache.shared
            
            let texture = Texture(path: "remove_test.png")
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
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            sdl = mockSDL
            let cache = SpriteFrameCache.shared
            
            let texture1 = Texture(path: "clear1.png")
            let texture2 = Texture(path: "clear2.png")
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
        @Test
        func addSpriteFramesFromSheetAtPathLoadsAndRegistersFrames() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            // Mock file loading for sprite sheet
            given(mockSDL).loadFile(at: .value("test_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: ["sprite1", "sprite2"], imageName: "test_sheet.png"))
            
            sdl = mockSDL
            let cache = SpriteFrameCache.shared
            
            cache.addSpriteFrames(fromSheetAtPath: "test_sheet.json")
            
            #expect(cache.spriteFrame(named: "sprite1") != nil)
            #expect(cache.spriteFrame(named: "sprite2") != nil)
        }
        
        @Test
        func addSpriteFramesFromSheetAtPathSkipsIfAlreadyLoaded() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            // Mock file loading for sprite sheet
            given(mockSDL).loadFile(at: .value("cached_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: ["frame1"], imageName: "cached_sheet.png"))
            
            sdl = mockSDL
            let cache = SpriteFrameCache.shared
            
            // First load
            cache.addSpriteFrames(fromSheetAtPath: "cached_sheet.json")
            
            // Second load should be skipped (no additional file loading)
            cache.addSpriteFrames(fromSheetAtPath: "cached_sheet.json")
            
            // Verify file was only loaded once
            verify(mockSDL).loadFile(at: .value("cached_sheet.json")).called(1)
            
            #expect(cache.spriteFrame(named: "frame1") != nil)
        }
        
        @Test
        func addSpriteFramesFromSheetAtPathWithForceReloadsSheetAndOverwritesManualFrames() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            // Mock file loading for sprite sheet
            given(mockSDL).loadFile(at: .value("force_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: ["conflicting_frame"], imageName: "force_sheet.png"))
            
            sdl = mockSDL
            let cache = SpriteFrameCache.shared
            
            // First load
            cache.addSpriteFrames(fromSheetAtPath: "force_sheet.json")
            #expect(cache.spriteFrame(named: "conflicting_frame")?.frame.width.isApproximatelyEqual(to: 32) ?? false)
            
            // Add individual frame with same name (overwrites sheet frame)
            let texture = Texture(path: "individual.png")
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
            cache.addSpriteFrames(fromSheetAtPath: "force_sheet.json", force: true)
            
            // Verify file was loaded twice
            verify(mockSDL).loadFile(at: .value("force_sheet.json")).called(2)
            
            // Frame should now be back to the sheet version (32x32)
            #expect(cache.spriteFrame(named: "conflicting_frame") != nil)
            #expect(cache.spriteFrame(named: "conflicting_frame")?.frame.width.isApproximatelyEqual(to: 32) ?? false)
        }
        
        @Test
        func addSpriteFramesFromSheetAtPathHandlesEmptySheet() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            // Mock file loading for empty sprite sheet
            given(mockSDL).loadFile(at: .value("empty_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: [], imageName: "empty_sheet.png"))
            
            sdl = mockSDL
            let cache = SpriteFrameCache.shared
            
            cache.addSpriteFrames(fromSheetAtPath: "empty_sheet.json")
            
            // Should not have added any sprite frames
            #expect(cache.spriteFrame(named: "anything") == nil)
        }
        
        @Test
        func removeSpriteFramesFromSheetAtPathRemovesAllFrames() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            // Mock file loading for sprite sheet
            given(mockSDL).loadFile(at: .value("remove_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: ["frame1", "frame2", "frame3"], imageName: "remove_sheet.png"))
            
            sdl = mockSDL
            let cache = SpriteFrameCache.shared
            
            // Add sprite sheet frames
            cache.addSpriteFrames(fromSheetAtPath: "remove_sheet.json")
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
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            // Mock file loading for sprite sheet
            given(mockSDL).loadFile(at: .value("mixed_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: ["sheet_frame"], imageName: "mixed_sheet.png"))
            
            sdl = mockSDL
            let cache = SpriteFrameCache.shared
            
            // Add individual sprite frame and sheet frame
            let texture = Texture(path: "individual.png")
            let individualSpriteFrame = SpriteFrame(
                texture: texture,
                frame: Rect(x: 0, y: 0, width: 32, height: 32),
                rotated: false,
                offset: .zero,
                originalSize: Size(width: 32, height: 32)
            )
            cache.addSpriteFrame(individualSpriteFrame, withName: "individual")
            cache.addSpriteFrames(fromSheetAtPath: "mixed_sheet.json")
            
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
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            // Mock file loading for sprite sheet
            given(mockSDL).loadFile(at: .value("conflict_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: ["shared_name"], imageName: "conflict_sheet.png"))
            
            sdl = mockSDL
            let cache = SpriteFrameCache.shared
            
            // Add sheet frame
            cache.addSpriteFrames(fromSheetAtPath: "conflict_sheet.json")
            
            // Add individual frame with same name (overwrites sheet frame)
            let texture = Texture(path: "individual.png")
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
        func removeSpriteFrameFromSheetTrackedFrameUnloadsSheet() throws {
            let mockSDL = MockSDL()
            given(mockSDL).destroy(surface: .any).willReturn()
            given(mockSDL).destroy(texture: .any).willReturn()
            
            // Mock file loading for sprite sheet
            given(mockSDL).loadFile(at: .value("tracked_sheet.json")).willReturn(createMockSpriteSheetData(frameNames: ["tracked_frame"], imageName: "tracked_sheet.png"))
            
            sdl = mockSDL
            let cache = SpriteFrameCache.shared
            
            // Add sheet frame
            cache.addSpriteFrames(fromSheetAtPath: "tracked_sheet.json")
            #expect(cache.spriteFrame(named: "tracked_frame") != nil)
            
            // Remove the frame individually should mark sheet as unloaded
            cache.removeSpriteFrame(named: "tracked_frame")
            #expect(cache.spriteFrame(named: "tracked_frame") == nil)
            
            // Adding the sheet again should reload it (not skip it)
            cache.addSpriteFrames(fromSheetAtPath: "tracked_sheet.json")
            
            // Verify file was loaded twice (once initially, once after individual removal)
            verify(mockSDL).loadFile(at: .value("tracked_sheet.json")).called(2)
            
            #expect(cache.spriteFrame(named: "tracked_frame") != nil)
        }
    }
}

