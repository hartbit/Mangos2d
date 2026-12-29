import Testing
import Foundation
import SDL
import Mockable
@testable import Mangos2d

/// Covers the content-boxing primitives: the `Director.handleResize` /
/// `updateWindowSizeAndScale` math for `minAspectRatio` (letterbox) and `maxAspectRatio`
/// (pillarbox), the resulting touch mapping, the `didChangeMetrics` lifecycle notification,
/// and the SDL window events that trigger recalculation. The window size, display scale,
/// and safe area are stubbed through the mock-SDL trait, which also resets the shared
/// `Director` boxing state after each test.
@Suite(.mockingSDL)
@MainActor
struct ViewportTests {
    /// Stubs the SDL window queries with the given values. Previously registered
    /// stubs are cleared so a test can re-stub with fresh values. The safe area
    /// is given in points and defaults to the full window. It's converted to
    /// pixels on Android, as that's what SDL returns there.
    private func stubWindow(
        pixelWidth: Double,
        pixelHeight: Double,
        displayScale: Double,
        safeArea: Rect? = nil
    ) {
        var sdlSafeArea = safeArea ?? Rect(
            x: 0,
            y: 0,
            width: pixelWidth / displayScale,
            height: pixelHeight / displayScale
        )
        #if os(Android)
        sdlSafeArea = sdlSafeArea.scaled(by: displayScale)
        #endif

        mockSDL.reset([.given])
        given(mockSDL).getWindowSizeInPixels(.any)
            .willReturn(Size(width: pixelWidth, height: pixelHeight))
        given(mockSDL).getWindowDisplayScale(.any)
            .willReturn(displayScale)
        given(mockSDL).getWindowSafeArea(.any)
            .willReturn(sdlSafeArea)
    }

    /// Stubs the SDL window queries with the given values and triggers a resize.
    private func resize(
        _ director: Director,
        pixelWidth: Double,
        pixelHeight: Double,
        displayScale: Double,
        safeArea: Rect? = nil
    ) throws {
        stubWindow(
            pixelWidth: pixelWidth,
            pixelHeight: pixelHeight,
            displayScale: displayScale,
            safeArea: safeArea
        )
        try director.handleResize()
    }

    /// Sends an event of the given type through the Director's SDL event entry point.
    private func sendEvent(_ type: SDL_EventType, to director: Director) throws {
        var event = SDL_Event()
        event.type = type.rawValue
        try director.event(&event)
    }

    private func makeTouch(x: Float, y: Float) -> Touch {
        var event = SDL_TouchFingerEvent()
        event.type = SDL_EVENT_FINGER_DOWN
        event.x = x
        event.y = y
        return Touch(event: event)
    }

    private final class MetricsTrackingScene: Scene {
        var didChangeMetricsCount = 0
        override func didChangeMetrics() {
            super.didChangeMetrics()
            didChangeMetricsCount += 1
        }
    }

    private final class MetricsTrackingNode: Node {
        var didChangeMetricsCount = 0
        override func didChangeMetrics() {
            super.didChangeMetrics()
            didChangeMetricsCount += 1
        }
    }

    // MARK: - Content layout math

    @Test("A window within the max aspect ratio is not pillarboxed")
    func noPillarboxWithinMaxAspect() throws {
        let director = Director.shared
        director.maxAspectRatio = 0.6

        // 1080x2400 @3x -> 360x800 pt, aspect 0.45 < 0.6.
        try resize(director, pixelWidth: 1080, pixelHeight: 2400, displayScale: 3)

        #expect(!director.isBoxed)
        #expect(director.viewport == Rect(origin: .zero, size: Size(width: 360, height: 800)))
        #expect(director.fullWindowSize == director.windowSize)
    }

    @Test("A window wider than the max aspect ratio is pillarboxed and centered")
    func pillarboxWhenWiderThanMaxAspect() throws {
        let director = Director.shared
        director.maxAspectRatio = 0.6

        // 1600x2000 @2x -> 800x1000 pt, aspect 0.8 > 0.6.
        // Content width px = floor2(2000 * 0.6) = 1200; offset px = (1600 - 1200) / 2 = 200.
        try resize(director, pixelWidth: 1600, pixelHeight: 2000, displayScale: 2)

        #expect(director.isBoxed)
        #expect(director.fullWindowSize == Size(width: 800, height: 1000))
        #expect(director.viewport == Rect(
            origin: Point(x: 100, y: 0),            // 200/2
            size: Size(width: 600, height: 1000)    // 1200/2 x 2000/2
        ))
        #expect(director.viewportInPixels.x == 200)
        #expect(director.viewportInPixels.y == 0)
        #expect(director.viewportInPixels.w == 1200)
        #expect(director.viewportInPixels.h == 2000)
        // Content aspect is exactly the cap.
        #expect((director.windowSize.width / director.windowSize.height).isApproximatelyEqual(to: 0.6))
        // Without insets, the whole content area is safe.
        #expect(director.safeArea == Rect(x: 0, y: 0, width: 600, height: 1000))
    }

    @Test("A window within the min aspect ratio is not letterboxed")
    func noLetterboxWithinMinAspect() throws {
        let director = Director.shared
        director.minAspectRatio = 0.4

        // 1080x2400 @3x -> 360x800 pt, aspect 0.45 > 0.4.
        try resize(director, pixelWidth: 1080, pixelHeight: 2400, displayScale: 3)

        #expect(!director.isBoxed)
        #expect(director.viewport == Rect(origin: .zero, size: Size(width: 360, height: 800)))
        #expect(director.fullWindowSize == director.windowSize)
    }

    @Test("A window narrower than the min aspect ratio is letterboxed and centered")
    func letterboxWhenNarrowerThanMinAspect() throws {
        let director = Director.shared
        director.minAspectRatio = 0.5

        // 1000x2400 @2x -> 500x1200 pt, aspect ~0.417 < 0.5.
        // Content height px = floor2(1000 / 0.5) = 2000; offset px = (2400 - 2000) / 2 = 200.
        try resize(director, pixelWidth: 1000, pixelHeight: 2400, displayScale: 2)

        #expect(director.isBoxed)
        #expect(director.fullWindowSize == Size(width: 500, height: 1200))
        #expect(director.viewport == Rect(
            origin: Point(x: 0, y: 100),           // 200/2
            size: Size(width: 500, height: 1000)   // 1000/2 x 2000/2
        ))
        #expect(director.viewportInPixels.x == 0)
        #expect(director.viewportInPixels.y == 200)
        #expect(director.viewportInPixels.w == 1000)
        #expect(director.viewportInPixels.h == 2000)
        // Content aspect is exactly the floor.
        #expect((director.windowSize.width / director.windowSize.height).isApproximatelyEqual(to: 0.5))
        // Without insets, the whole content area is safe.
        #expect(director.safeArea == Rect(x: 0, y: 0, width: 500, height: 1000))
    }

    @Test("Nil aspect ratio bounds disable boxing")
    func disabledWhenNil() throws {
        let director = Director.shared
        director.minAspectRatio = nil
        director.maxAspectRatio = nil

        try resize(director, pixelWidth: 2000, pixelHeight: 2000, displayScale: 2)

        #expect(!director.isBoxed)
        #expect(director.viewport == Rect(origin: .zero, size: Size(width: 1000, height: 1000)))
    }

    @Test("The safe-area aspect ratio mode boxes based on the safe area")
    func safeAreaModeUsesSafeAreaRatio() throws {
        let director = Director.shared
        director.maxAspectRatio = 0.6
        director.aspectRatioMode = .safeArea

        // Window 1200x2000 px @2x -> 600x1000 pt is exactly at the cap (0.6), but the
        // safe area is 600x800 pt, aspect 0.75 > 0.6. The safe area is in points, so
        // the viewport math must scale it to pixels:
        // content width px = floor2(800pt * 2 * 0.6) = 960; offset px = (1200 - 960) / 2 = 120.
        try resize(
            director,
            pixelWidth: 1200,
            pixelHeight: 2000,
            displayScale: 2,
            safeArea: Rect(x: 0, y: 100, width: 600, height: 800)
        )

        #expect(director.isBoxed)
        #expect(director.viewport == Rect(
            origin: Point(x: 60, y: 0),             // 120/2
            size: Size(width: 480, height: 1000)    // 960/2 x 2000/2
        ))
        #expect(director.viewportInPixels.x == 120)
        #expect(director.viewportInPixels.w == 960)
        #expect(director.viewportInPixels.h == 2000)
        // The safe part of the content sits at the ratio cap.
        #expect((director.safeArea.width / director.safeArea.height).isApproximatelyEqual(to: 0.6))
    }

    @Test("The safe-area aspect ratio mode letterboxes based on the safe area")
    func safeAreaModeLetterboxesBasedOnSafeAreaRatio() throws {
        let director = Director.shared
        director.minAspectRatio = 0.5
        director.aspectRatioMode = .safeArea

        // Window 1000x2000 px @2x -> 500x1000 pt is exactly at the floor (0.5), but
        // symmetric 50 pt side insets leave a 400x1000 pt safe area, aspect 0.4 < 0.5.
        // Content height px = floor2(400pt * 2 / 0.5) = 1600; offset px = (2000 - 1600) / 2 = 200.
        try resize(
            director,
            pixelWidth: 1000,
            pixelHeight: 2000,
            displayScale: 2,
            safeArea: Rect(x: 50, y: 0, width: 400, height: 1000)
        )

        #expect(director.isBoxed)
        #expect(director.viewport == Rect(
            origin: Point(x: 0, y: 100),           // 200/2
            size: Size(width: 500, height: 800)    // 1000/2 x 1600/2
        ))
        #expect(director.viewportInPixels.y == 200)
        #expect(director.viewportInPixels.w == 1000)
        #expect(director.viewportInPixels.h == 1600)
        #expect(director.safeArea == Rect(x: 50, y: 0, width: 400, height: 800))
        // The safe part of the content sits at the ratio floor.
        #expect((director.safeArea.width / director.safeArea.height).isApproximatelyEqual(to: 0.5))
    }

    @Test("In safe-area mode, the window-centered letterbox leaves a safe region at the ratio floor")
    func safeAreaModeLetterboxSafeRegionMeetsRatioFloor() throws {
        let director = Director.shared
        director.minAspectRatio = 0.5
        director.aspectRatioMode = .safeArea

        // Window 1000x3000 px @2x -> 500x1500 pt. The safe area has a 400 pt
        // top-only inset: 500x1100 pt -> 1000x2200 px, aspect ~0.45 < 0.5.
        // The safe part of the content must be 1000 / 0.5 = 2000 px tall. A
        // window-centered 2000 px viewport would span [500, 2500] and lose
        // 300 px to the top inset (safe starts at 800), so the viewport grows
        // by twice that: 2600 px, spanning [200, 2800], of which [800, 2800]
        // is safe -> exactly 2000 px.
        try resize(
            director,
            pixelWidth: 1000,
            pixelHeight: 3000,
            displayScale: 2,
            safeArea: Rect(x: 0, y: 400, width: 500, height: 1100)
        )

        #expect(director.isBoxed)
        #expect(director.viewportInPixels.y == 200)
        #expect(director.viewportInPixels.h == 2600)
        #expect(director.viewport == Rect(
            origin: Point(x: 0, y: 100),
            size: Size(width: 500, height: 1300)
        ))
        // The safe part of the content sits at the ratio floor.
        #expect(director.safeArea == Rect(x: 0, y: 300, width: 500, height: 1000))
        #expect((director.safeArea.width / director.safeArea.height).isApproximatelyEqual(to: 0.5))
    }

    @Test("In safe-area mode, the window-centered pillarbox leaves a safe region at the ratio cap")
    func safeAreaModePillarboxSafeRegionMeetsRatioCap() throws {
        let director = Director.shared
        director.maxAspectRatio = 1.4
        director.aspectRatioMode = .safeArea

        // Window 2400x1000 px @2x -> 1200x500 pt. The safe area has a 320 pt
        // left inset and an 80 pt right inset: 800x500 pt -> 1600x1000 px,
        // aspect 1.6 > 1.4.
        // The safe part of the content must be 1000 * 1.4 = 1400 px wide. A
        // window-centered 1400 px viewport would span [500, 1900] and lose
        // 140 px to the left inset (safe starts at 640), so the viewport grows
        // by twice that: 1680 px, spanning [360, 2040], of which [640, 2040]
        // is safe -> exactly 1400 px.
        try resize(
            director,
            pixelWidth: 2400,
            pixelHeight: 1000,
            displayScale: 2,
            safeArea: Rect(x: 320, y: 0, width: 800, height: 500)
        )

        #expect(director.isBoxed)
        #expect(director.viewportInPixels.x == 360)
        #expect(director.viewportInPixels.w == 1680)
        #expect(director.viewport == Rect(
            origin: Point(x: 180, y: 0),
            size: Size(width: 840, height: 500)
        ))
        // The safe part of the content sits at the ratio cap.
        #expect(director.safeArea == Rect(x: 140, y: 0, width: 700, height: 500))
        #expect((director.safeArea.width / director.safeArea.height).isApproximatelyEqual(to: 1.4))
    }

    // MARK: - Safe area

    @Test("The safe area passes through unchanged in points when not boxed")
    func unboxedSafeAreaPassthrough() throws {
        let director = Director.shared

        // 1080x2400 @3x -> 360x800 pt, iOS-style insets in points.
        let insetSafeArea = Rect(x: 0, y: 34, width: 360, height: 732)
        try resize(director, pixelWidth: 1080, pixelHeight: 2400, displayScale: 3, safeArea: insetSafeArea)

        #expect(!director.isBoxed)
        #expect(director.safeArea == insetSafeArea)
    }

    @Test("Safe-area insets wider than the pillarbox bars survive in content coordinates")
    func pillarboxMapsSafeAreaIntoContentCoordinates() throws {
        let director = Director.shared
        director.maxAspectRatio = 0.6

        // Full window 800x1000 pt, content 600 wide, bars 100 pt each side.
        // Symmetric 120 pt side insets are wider than the bars, so 20 pt of
        // inset remains on each side of the content area.
        try resize(
            director,
            pixelWidth: 1600,
            pixelHeight: 2000,
            displayScale: 2,
            safeArea: Rect(x: 120, y: 0, width: 560, height: 1000)
        )

        #expect(director.isBoxed)
        #expect(director.safeArea == Rect(x: 20, y: 0, width: 560, height: 1000))
    }

    @Test("Safe-area insets narrower than the pillarbox bars clamp to the content edge")
    func pillarboxClampsSafeAreaInsetsNarrowerThanBars() throws {
        let director = Director.shared
        director.maxAspectRatio = 0.6

        // Full window 800x1000 pt, content 600 wide, bars 100 pt each side.
        // Symmetric 40 pt side insets fall entirely inside the bars, so the
        // whole content area is safe.
        try resize(
            director,
            pixelWidth: 1600,
            pixelHeight: 2000,
            displayScale: 2,
            safeArea: Rect(x: 40, y: 0, width: 720, height: 1000)
        )

        #expect(director.isBoxed)
        #expect(director.safeArea == Rect(x: 0, y: 0, width: 600, height: 1000))
    }

    @Test("An asymmetric safe area is intersected with the pillarboxed content area")
    func pillarboxIntersectsAsymmetricSafeArea() throws {
        let director = Director.shared
        director.maxAspectRatio = 0.6

        // Full window 800x1000 pt, content 600 wide, bars 100 pt each side.
        // A left-only 120 pt inset: the safe area spans [120, 800] and the content
        // [100, 700] in window coordinates, so the content-local safe area is
        // [20, 600] -> 580 wide, not the full safe-area width.
        try resize(
            director,
            pixelWidth: 1600,
            pixelHeight: 2000,
            displayScale: 2,
            safeArea: Rect(x: 120, y: 0, width: 680, height: 1000)
        )
        #expect(director.safeArea == Rect(x: 20, y: 0, width: 580, height: 1000))

        // Mirrored, a right-only 120 pt inset: the safe area spans [0, 680], so the
        // content-local safe area is [0, 580] -> the remaining 20 pt of inset cuts
        // into the content's right edge.
        try resize(
            director,
            pixelWidth: 1600,
            pixelHeight: 2000,
            displayScale: 2,
            safeArea: Rect(x: 0, y: 0, width: 680, height: 1000)
        )
        #expect(director.safeArea == Rect(x: 0, y: 0, width: 580, height: 1000))
    }

    @Test("An asymmetric safe area is intersected with the letterboxed content area")
    func letterboxIntersectsAsymmetricSafeArea() throws {
        let director = Director.shared
        director.minAspectRatio = 0.5

        // Full window 500x1200 pt, content 1000 tall, bars 100 pt top and bottom.
        // A 150 pt inset on the y-origin edge only: the safe area spans [150, 1200]
        // and the content [100, 1100] in window coordinates, so the content-local
        // safe area is [50, 1000] -> 950 tall, not the full safe-area height.
        try resize(
            director,
            pixelWidth: 1000,
            pixelHeight: 2400,
            displayScale: 2,
            safeArea: Rect(x: 0, y: 150, width: 500, height: 1050)
        )
        #expect(director.safeArea == Rect(x: 0, y: 50, width: 500, height: 950))

        // Mirrored, a 150 pt inset on the far edge only: the safe area spans
        // [0, 1050], so the content-local safe area is [0, 950] -> the remaining
        // 50 pt of inset cuts into the content's far edge.
        try resize(
            director,
            pixelWidth: 1000,
            pixelHeight: 2400,
            displayScale: 2,
            safeArea: Rect(x: 0, y: 0, width: 500, height: 1050)
        )
        #expect(director.safeArea == Rect(x: 0, y: 0, width: 500, height: 950))
    }

    @Test("A safe area entirely inside the bars leaves no safe content area")
    func safeAreaEntirelyInsideBarsIsEmpty() throws {
        let director = Director.shared
        director.maxAspectRatio = 0.6

        // Full window 800x1000 pt, content 600 wide, bars 100 pt each side.
        // The safe area lies entirely within the left bar, so no part of the
        // content area is safe.
        try resize(
            director,
            pixelWidth: 1600,
            pixelHeight: 2000,
            displayScale: 2,
            safeArea: Rect(x: 0, y: 0, width: 60, height: 1000)
        )

        #expect(director.isBoxed)
        #expect(director.safeArea == .zero)
    }

    @Test("Safe-area insets taller than the letterbox bars survive in content coordinates")
    func letterboxMapsSafeAreaIntoContentCoordinates() throws {
        let director = Director.shared
        director.minAspectRatio = 0.5

        // Full window 500x1200 pt, content 1000 tall, bars 100 pt top and bottom.
        // Symmetric 150 pt vertical insets are taller than the bars, so 50 pt of
        // inset remains above and below the content area.
        try resize(
            director,
            pixelWidth: 1000,
            pixelHeight: 2400,
            displayScale: 2,
            safeArea: Rect(x: 0, y: 150, width: 500, height: 900)
        )

        #expect(director.isBoxed)
        #expect(director.safeArea == Rect(x: 0, y: 50, width: 500, height: 900))
    }

    // MARK: - Touch mapping

    @Test("Touches map through the content offset while pillarboxed")
    func touchMapsThroughContentOffset() throws {
        let director = Director.shared
        director.maxAspectRatio = 0.6
        // Full window 800x1000 pt, content 600 wide, offset 100 pt.
        try resize(director, pixelWidth: 1600, pixelHeight: 2000, displayScale: 2)

        // Center of the full window is the center of the content area.
        let center = makeTouch(x: 0.5, y: 0.5).location(in: nil)
        #expect(center.x.isApproximatelyEqual(to: 300))   // content center
        #expect(center.y.isApproximatelyEqual(to: 500))

        // The left edge of the content area (100pt into an 800pt window = 0.125 normalized) maps to 0.
        let leftEdge = makeTouch(x: 0.125, y: 0).location(in: nil)
        #expect(leftEdge.x.isApproximatelyEqual(to: 0))

        // A touch in the left bar maps to a negative x (outside the content rect -> fails hit-testing).
        let inBar = makeTouch(x: 0.0, y: 0.5).location(in: nil)
        #expect(inBar.x < 0)
    }

    @Test("Touches map through the content offset while letterboxed")
    func touchMapsThroughVerticalContentOffset() throws {
        let director = Director.shared
        director.minAspectRatio = 0.5
        // Full window 500x1200 pt, content 1000 tall, offset 100 pt.
        try resize(director, pixelWidth: 1000, pixelHeight: 2400, displayScale: 2)

        // Center of the full window is the center of the content area.
        let center = makeTouch(x: 0.5, y: 0.5).location(in: nil)
        #expect(center.x.isApproximatelyEqual(to: 250))
        #expect(center.y.isApproximatelyEqual(to: 500))   // content center

        // A touch in the top bar maps to a negative y (outside the content rect -> fails hit-testing).
        let inBar = makeTouch(x: 0.5, y: 0.0).location(in: nil)
        #expect(inBar.y < 0)
    }

    // MARK: - didChangeMetrics notification

    @Test("A size change notifies the scene and its descendants once each")
    func sizeChangeNotifiesSubtree() throws {
        let director = Director.shared
        try resize(director, pixelWidth: 720, pixelHeight: 1280, displayScale: 2) // 360x640 pt

        let scene = MetricsTrackingScene()
        let child = MetricsTrackingNode()
        scene.addChild(child)
        director.presentScene(scene)

        scene.didChangeMetricsCount = 0
        child.didChangeMetricsCount = 0

        try resize(director, pixelWidth: 1000, pixelHeight: 1000, displayScale: 2) // 500x500 pt

        #expect(scene.didChangeMetricsCount == 1)
        #expect(child.didChangeMetricsCount == 1)

        director.presentScene(nil)
    }

    @Test("A resize to the same content size does not notify")
    func noNotificationWhenSizeUnchanged() throws {
        let director = Director.shared
        try resize(director, pixelWidth: 720, pixelHeight: 1280, displayScale: 2)

        let scene = MetricsTrackingScene()
        director.presentScene(scene)
        scene.didChangeMetricsCount = 0

        // Same pixel size and scale -> same content size -> no notification.
        try resize(director, pixelWidth: 720, pixelHeight: 1280, displayScale: 2)

        #expect(scene.didChangeMetricsCount == 0)

        director.presentScene(nil)
    }

    // MARK: - Window events

    @Test("A pixel-size-changed event recalculates the window size and viewport")
    func pixelSizeChangedEventRecalculates() throws {
        let director = Director.shared
        director.maxAspectRatio = 0.6
        try resize(director, pixelWidth: 720, pixelHeight: 1280, displayScale: 2) // 360x640 pt
        #expect(!director.isBoxed)

        // The window grows wider than the cap -> the event re-runs the boxing math.
        stubWindow(pixelWidth: 1600, pixelHeight: 2000, displayScale: 2)
        try sendEvent(SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED, to: director)

        #expect(director.isBoxed)
        #expect(director.fullWindowSize == Size(width: 800, height: 1000))
        #expect(director.viewport == Rect(
            origin: Point(x: 100, y: 0),
            size: Size(width: 600, height: 1000)
        ))
    }

    @Test("A display-scale-changed event recalculates the scale and window size")
    func displayScaleChangedEventRecalculates() throws {
        let director = Director.shared
        try resize(director, pixelWidth: 1600, pixelHeight: 2000, displayScale: 2) // 800x1000 pt

        // Same pixel size on a denser display -> half the size in points.
        stubWindow(pixelWidth: 1600, pixelHeight: 2000, displayScale: 4)
        try sendEvent(SDL_EVENT_WINDOW_DISPLAY_SCALE_CHANGED, to: director)

        #expect(director.displayScale == 4)
        #expect(director.fullWindowSize == Size(width: 400, height: 500))
    }

    @Test("A safe-area-changed event recalculates boxing in safe-area mode")
    func safeAreaChangedEventRecalculatesInSafeAreaMode() throws {
        let director = Director.shared
        director.maxAspectRatio = 0.6
        director.aspectRatioMode = .safeArea

        // 600x1000 pt window with a full-window safe area: aspect 0.6, not boxed.
        try resize(director, pixelWidth: 1200, pixelHeight: 2000, displayScale: 2)
        #expect(!director.isBoxed)

        // The safe area shrinks to 600x800 pt (aspect 0.75 > 0.6) -> pillarboxed.
        stubWindow(
            pixelWidth: 1200,
            pixelHeight: 2000,
            displayScale: 2,
            safeArea: Rect(x: 0, y: 100, width: 600, height: 800)
        )
        try sendEvent(SDL_EVENT_WINDOW_SAFE_AREA_CHANGED, to: director)

        #expect(director.isBoxed)
        #expect(director.viewport == Rect(
            origin: Point(x: 60, y: 0),
            size: Size(width: 480, height: 1000)
        ))
    }

    @Test("A safe-area-changed event refreshes the safe area in window aspect-ratio mode")
    func safeAreaChangedEventRefreshesSafeAreaInWindowMode() throws {
        let director = Director.shared
        try resize(
            director,
            pixelWidth: 1080,
            pixelHeight: 2400,
            displayScale: 3,
            safeArea: Rect(x: 0, y: 34, width: 360, height: 732)
        )

        // The insets change without a size change (e.g. system bars toggling).
        // Even though the safe area can't affect boxing in window mode, the
        // `safeArea` property must still pick up the new insets.
        let newSafeArea = Rect(x: 0, y: 0, width: 360, height: 800)
        stubWindow(pixelWidth: 1080, pixelHeight: 2400, displayScale: 3, safeArea: newSafeArea)
        try sendEvent(SDL_EVENT_WINDOW_SAFE_AREA_CHANGED, to: director)

        #expect(director.safeArea == newSafeArea)
    }

    // MARK: - Boxed render path

    /// A MockRenderer with every void render call stubbed, ready to be injected
    /// into the Director for one `iterate()`.
    private func makeStubbedRenderer() -> MockRenderer {
        let renderer = MockRenderer()
        given(renderer).setViewport(.any).willReturn()
        given(renderer).setDrawColor(.any).willReturn()
        given(renderer).clear().willReturn()
        given(renderer).fillRect(.any).willReturn()
        given(renderer).present().willReturn()
        return renderer
    }

    @Test("The boxed render path paints the bars, fills the content viewport, and restores before present")
    func boxedRenderPathPaintsBarsAndFillsContent() throws {
        let director = Director.shared
        director.maxAspectRatio = 0.6
        // 1600x2000 @2x pillarboxed -> viewport (x:200, y:0, w:1200, h:2000) px.
        try resize(director, pixelWidth: 1600, pixelHeight: 2000, displayScale: 2)
        #expect(director.isBoxed)

        // Distinct colors so the two setDrawColor calls can be told apart.
        let barColor = Color(red: 1, green: 0, blue: 0, alpha: 1)
        let sceneColor = Color(red: 0, green: 0, blue: 1, alpha: 1)
        director.boxBarsColor = barColor
        let scene = Scene()
        scene.backgroundColor = sceneColor
        director.presentScene(scene)

        let renderer = makeStubbedRenderer()
        director.renderer = renderer
        try director.iterate()

        // Bars: the full window is cleared to the bar color first.
        verify(renderer).setDrawColor(.matching { $0 == barColor }).called(1)
        verify(renderer).clear().called(1)
        // Content: the viewport is set to the pixel content rect and filled with
        // the scene color in viewport-relative coordinates (origin 0, viewport size).
        verify(renderer)
            .setViewport(.matching { $0?.x == 200 && $0?.y == 0 && $0?.w == 1200 && $0?.h == 2000 })
            .called(1)
        verify(renderer).setDrawColor(.matching { $0 == sceneColor }).called(1)
        verify(renderer)
            .fillRect(.matching { $0?.x == 0 && $0?.y == 0 && $0?.w == 1200 && $0?.h == 2000 })
            .called(1)
        // The full-window viewport is set twice: before the bar clear, and again
        // to restore it before present (so the next frame starts clean).
        verify(renderer).setViewport(.matching { $0 == nil }).called(2)
        verify(renderer).present().called(1)

        director.presentScene(nil)
    }

    @Test("The unboxed render path clears the full window with no bars and no viewport restore")
    func unboxedRenderPathClearsFullWindow() throws {
        let director = Director.shared
        // No aspect constraints -> not boxed.
        try resize(director, pixelWidth: 1000, pixelHeight: 1000, displayScale: 2)
        #expect(!director.isBoxed)

        let scene = Scene()
        scene.backgroundColor = Color(red: 0, green: 0, blue: 1, alpha: 1)
        director.presentScene(scene)

        let renderer = makeStubbedRenderer()
        director.renderer = renderer
        try director.iterate()

        // Fast path: a single full-window clear to the scene color, no bars.
        verify(renderer).setDrawColor(.matching { $0 == scene.backgroundColor }).called(1)
        verify(renderer).clear().called(1)
        verify(renderer).fillRect(.any).called(0)
        // The viewport is set to full-window once and never restored (not boxed),
        // and the content viewport is never set.
        verify(renderer).setViewport(.matching { $0 == nil }).called(1)
        verify(renderer).setViewport(.matching { $0 != nil }).called(0)
        verify(renderer).present().called(1)

        director.presentScene(nil)
    }
}
