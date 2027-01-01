import Foundation
import SDL
import SDLImage
import SDLTTF
import SDLMixer

/// The mode to calculate aspect ratio with.
public enum AspectRatioMode {
    case window
    case safeArea
}

@MainActor
public final class Director {
    /// The singleton Director instance.
    public static let shared = Director()

    /// Whether to show the FPS counter.
    public var showsFps = false

    /// Whether the update logic and animation are paused.
    public var isPaused = false

    /// The calculated number of frames drawn per second.
    public private(set) var framesPerSecond: Double = 0

    /// The size of the window in points.
    ///
    /// When the window is pillarboxed (see `maxAspectRatio`), this is narrower
    /// than the real physical window. When the window is letterboxed (see
    /// `minAspectRatio`), this is wider than the real physical window.
    public var windowSize: Size { viewport.size }

    /// The safe area in points, accounting for system UI like notches and
    /// status bars.
    public internal(set) var safeArea: Rect = .zero

    /// The display scale.
    public internal(set) var displayScale: Double = 1

    /// The minimum aspect ratio.
    ///
    /// When the aspect ratio of `aspectRatioMode` is narrower than this ratio,
    /// content is letterboxed.
    ///
    /// - Note: The color of the bars are configured with `boxBarsColor`.
    public var minAspectRatio: Double? {
        didSet {
            guard isInitialized else { return }
            do { try handleResize() } catch { logError("\(error)") }
        }
    }

    /// The maximum aspect ratio.
    ///
    /// When the aspect ratio of `aspectRatioMode` is wider than this ratio,
    /// content is pillarboxed.
    ///
    /// - Note: The color of the bars are configured with `boxBarsColor`.
    public var maxAspectRatio: Double? {
        didSet {
            guard isInitialized else { return }
            do { try handleResize() } catch { logError("\(error)") }
        }
    }

    /// The mode to calculate the aspect ratio.
    ///
    /// This is used to detect whether we are below the `minAspectRatio` or
    /// above the `maxAspectRatio` and apply letter or pillar boxing to respect
    /// those limits.
    public var aspectRatioMode: AspectRatioMode = .window {
        didSet {
            guard isInitialized else { return }
            do { try handleResize() } catch { logError("\(error)") }
        }
    }

    /// The color of the letterbox/pillarbox bars.
    public var boxBarsColor: Color = .black

    /// Whether the content area is currently pillarboxed or letterboxed.
    public internal(set) var isBoxed = false

    /// The currently presented scene.
    public private(set) var scene: Scene?

    /// A Boolean value that determines whether the Director ignores sibling order when rendering drawable nodes.
    ///
    /// When `true`, drawable nodes are grouped by texture and rendered to minimize texture binding changes,
    /// which can improve rendering performance. Z-position ordering is still honored - nodes are first
    /// sorted by z-position, then grouped by texture within each z-position layer.
    /// When `false` (default), nodes are rendered in strict z-position and sibling order.
    public var ignoresSiblingOrder: Bool {
        get { renderQueue.ignoresSiblingOrder }
        set { renderQueue.ignoresSiblingOrder = newValue }
    }

    /// Whether a scene transition is currently animating.
    ///
    /// While `true`, the engine suppresses new touch-began events so users cannot trigger
    /// overlapping transitions by tapping during the animation. Derived from `activeTransition`.
    internal var isTransitioning: Bool { activeTransition != nil }

    /// The full window size in points, as returned by SDL, before applying any
    /// pillarboxing/letterboxing.
    internal var fullWindowSize: Size = .zero

    /// The viewport in points, while pillarboxed/letterboxed.
    public internal(set) var viewport: Rect = .zero

    /// The vieport in pixels, fed to SDL while pillarboxed/letterboxed.
    internal var viewportInPixels = SDL_Rect(x: 0, y: 0, w: 0, h: 0)

    internal var orgName: String = ""
    internal var appName: String = ""
    internal var renderer: (any Renderer)!

    /// The queue of nodes to render.
    private let renderQueue = RenderQueue()

    /// The in-flight scene transition, if any. Retained so the transition can be finalized
    /// immediately when a new scene is presented before the transition completes, which keeps
    /// transitions from overlapping and leaving the render queue with nodes from two trees.
    private var activeTransition: ActiveTransition?

    private var window: OpaquePointer!
    private var counterFrequency: Double = 0
    private var lastCounter: Uint64 = 0
    private var deltaTime: TimeInterval = 0
    private var framesSinceLastFpsUpdate: UInt64 = 0
    private var deltaTimeSinceLastFpsUpdate: TimeInterval = 0
    private let eventDispatcher = EventDispatcher()
    private var isInitialized = false

    /// Whether the callbacks of the scene that is being replaced are running.
    private var isLeavingScene = false

    /// The debug FPS overlay label, created lazily the first time the counter is drawn.
    private var fpsLabel: LabelNode?

    private init() {}
}

// MARK: - SDL Callbacks & Lifecycle

extension Director {
    /// Function to call on the Director at SDL_AppInit.
    public func initialize(
        orgName: String,
        appName: String,
        appVersion: String,
        appIdentifier: String,
        windowWidth: Int32 = 0,
        windowHeight: Int32 = 0
    ) throws {
        // On Android, route @MainActor work onto the SDL thread. Must run before
        // any @MainActor async work is scheduled. No-op on other platforms.
        installSDLMainExecutor()

        self.orgName = orgName
        self.appName = appName

        try sdlCall(SDL_SetAppMetadata(appName, appVersion, appIdentifier))
        // `AudioEngine` starts the audio itself, as the game must still run on a device that has none.
        try sdlCall(SDL_Init(SDL_INIT_VIDEO))
        try sdlCall(TTF_Init())
        try sdlCall(MIX_Init())

        let windowFlags: SDL_WindowFlags = SDL_WindowFlags.highPixelDensity | SDL_WindowFlags.resizable
        var rendererPtr: OpaquePointer!
        try sdlCall(SDL_CreateWindowAndRenderer(appName, windowWidth, windowHeight, windowFlags, &window, &rendererPtr))
        let sdlRenderer = SDLRenderer(rendererPtr)
        renderer = sdlRenderer

        try updateWindowSizeAndScale()
        isInitialized = true

        try sdlCall(SDL_ShowWindow(window))
        sdlRenderer.setVSync(interval: 1)

        counterFrequency = Double(SDL_GetPerformanceFrequency())
    }

    /// Function to call on the Director at SDL_AppIterate.
    public func iterate() throws {
        // Run any @MainActor jobs queued for the SDL thread. No-op off Android.
        drainSDLMainExecutor()

        updateDeltaTime()
        updateFramesPerSecond()

        guard !isPaused else {
            return
        }

        if let scene {
            scene.update(deltaTime: deltaTime)
            updateViewportAndFillScene(scene)
            renderQueue.render(with: renderer)

            if showsFps {
                renderFps()
            }

            // Restore the full-window viewport before presenting so the next
            // frame's clear (and any consumer that assumes a full-window
            // target) starts from a clean state.
            if isBoxed {
                renderer.setViewport(nil)
            }

            renderer.present()
        }
    }

    /// Function to call on the Director at SDL_AppEvent.
    public func event(_ event: UnsafeMutablePointer<SDL_Event>) throws {
        eventDispatcher.dispatchEvent(event)

        switch SDL_EventType(rawValue: event.pointee.type) {
        case SDL_EVENT_WILL_ENTER_BACKGROUND, SDL_EVENT_TERMINATING:
            // Persist preferences synchronously when the OS is about to background or terminate the
            // app. The process can be frozen or killed before the debounced write lands, and once the
            // engine stops iterating there is no guarantee an async save will run (on Android the
            // @MainActor executor is the SDL thread, which is no longer pumped), so a synchronous
            // save is the only reliable way to get last-moment state to disk.
            UserPreferences.standard.save()
        case SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED, SDL_EVENT_WINDOW_DISPLAY_SCALE_CHANGED, SDL_EVENT_WINDOW_SAFE_AREA_CHANGED:
            try handleResize()
        default:
            break
        }
    }

    /// Function to call on the Director at SDL_AppQuit.
    public func quit() {
        // Persist any pending preference writes before teardown so no state is lost.
        UserPreferences.standard.save()

        renderer = nil

        if window != nil {
            SDL_DestroyWindow(window)
        }

        MIX_Quit()
        TTF_Quit()
        SDL_Quit()
    }

    /// Posts a quit event, triggering a clean shutdown through `SDL_AppQuit`.
    public func requestQuit() {
        var event = SDL_Event()
        event.type = SDL_EVENT_QUIT.rawValue
        _ = SDL_PushEvent(&event)
    }
    
    private func updateDeltaTime() {
        let now = SDL_GetPerformanceCounter()
        
        // For the first frame, set an inital delta of 1/60th of a second.
        if lastCounter == 0 {
            deltaTime = 1.0 / 60.0
        } else {
            deltaTime = Double(now - lastCounter) / counterFrequency
        }
        
        lastCounter = now
    }
}

// MARK: - Window, Safe Area, and Viewport

extension Director {
    /// Handles a window resize (or display scale change) at runtime.
    internal func handleResize() throws {
        let oldWindowSize = windowSize
        let oldSafeArea = safeArea
        let oldDisplayScale = displayScale
        
        try updateWindowSizeAndScale()
        
        // The FPS overlay bakes the safe area and display scale into its font.
        if safeArea != oldSafeArea || displayScale != oldDisplayScale {
            fpsLabel = nil
        }

        if windowSize != oldWindowSize || safeArea != oldSafeArea || displayScale != oldDisplayScale {
            scene?.didChangeMetricsRecursive()
        }
    }

    private func updateViewportAndFillScene(_ scene: Scene) {
        if isBoxed {
            // `clear` ignores the viewport, so clear the whole window to
            // the bar color first, then fill the content rect with the
            // scene background inside the content viewport.
            renderer.setViewport(nil)
            renderer.setDrawColor(boxBarsColor)
            renderer.clear()

            renderer.setViewport(viewportInPixels)
            renderer.setDrawColor(scene.backgroundColor)
            renderer.fillRect(SDL_FRect(
                x: 0,
                y: 0,
                w: Float(viewportInPixels.w),
                h: Float(viewportInPixels.h)
            ))
        } else {
            // Fast path: no bars, render straight to the full window.
            renderer.setViewport(nil)
            renderer.setDrawColor(scene.backgroundColor)
            renderer.clear()
        }
    }

    /// Updates the `fullWindowSize` and `displayScale` from SDL, determines
    /// if pillar or letter-boxing is necessary to adhere to the limits of
    /// `minAspectRatio` and `maxAspectRatio`, and updates `isBoxed`,
    /// `viewportInPixels`, `viewportOffset`, `windowSize`, and `safeArea`
    /// to match.
    ///
    /// The aspect ratio is measured on the aspect-ratio area: the whole window
    /// in `.window` mode, or the safe area in `.safeArea` mode. When the ratio
    /// falls outside a limit, the viewport is boxed on the offending axis and
    /// centered in the window, sized so that the part of the viewport that
    /// lies *inside the aspect-ratio area* sits exactly at the violated limit:
    ///
    /// - As long as a window-centered viewport of the target size fits
    ///   entirely inside the aspect-ratio area, the viewport simply takes the
    ///   target size.
    /// - When the area's insets are asymmetric (possible in `.safeArea` mode),
    ///   a centered viewport larger than the unclipped maximum pokes out of
    ///   the area on the side with the larger inset. Growth past that point is
    ///   half wasted — only the unclipped side still adds to the part inside
    ///   the area — so the viewport takes twice the missing amount instead:
    ///   `2 * target - maxUnclipped`.
    ///
    /// For example, a pillarbox in `.safeArea` mode with a larger left inset
    /// (`+` marks the window center, which every viewport is centered on):
    ///
    /// ```
    /// window         |--------------------------+--------------------------|
    /// safe area                  |-------------------------------------|
    /// max unclipped              |==============+==============|
    /// viewport       |-------|==================+==================|-------|
    ///                 <-box-> <---------------- target -----------> <-box->
    ///                         ^^^
    ///                     clipped     (the part inside the area)
    /// ```
    ///
    /// `max unclipped` is the widest centered viewport still entirely inside
    /// the safe area — it touches the area's nearest edge. The final viewport
    /// overshoots that edge by the same amount it grew on the far side, so
    /// its part inside the area meets the target exactly. The letterbox case
    /// is identical on the vertical axis.
    ///
    /// In `.window` mode the aspect-ratio area is the window itself, nothing
    /// can clip, and the math reduces to plain window-centered boxing.
    private func updateWindowSizeAndScale() throws {
        let fullWindowSizeInPixels = try sdl.getWindowSizeInPixels(window)
        displayScale = try sdl.getWindowDisplayScale(window)
        fullWindowSize = fullWindowSizeInPixels / displayScale
        var fullSafeArea = try sdl.getWindowSafeArea(window)

        // Android returns pixel coordinates, so scale down to points.
        #if os(Android)
        fullSafeArea.origin /= displayScale
        fullSafeArea.size /= displayScale
        #endif
        
        let aspectRatioAreaInPixels: Rect
        switch aspectRatioMode {
        case .window:
            aspectRatioAreaInPixels = Rect(origin: .zero, size: fullWindowSizeInPixels)
        case .safeArea:
            aspectRatioAreaInPixels = fullSafeArea.scaled(by: displayScale)
        }

        var viewportSizeInPixels = fullWindowSizeInPixels

        let aspectRatio = aspectRatioAreaInPixels.width / aspectRatioAreaInPixels.height
        if let minAspectRatio, aspectRatio < minAspectRatio {
            // The tallest window-centered viewport whose top edge is still inside
            // the aspect-ratio area, and likewise for the bottom edge.
            let maxHeightBeforeTopClips = fullWindowSizeInPixels.height - 2 * aspectRatioAreaInPixels.top
            let maxHeightBeforeBottomClips = 2 * aspectRatioAreaInPixels.bottom - fullWindowSizeInPixels.height
            // The tallest window-centered viewport that lies entirely inside the
            // aspect-ratio area; beyond it, the nearest edge clips the viewport.
            let maxUnclippedHeight = min(maxHeightBeforeTopClips, maxHeightBeforeBottomClips)
            let targetHeight = aspectRatioAreaInPixels.width / minAspectRatio
            // Past maxUnclippedHeight the viewport keeps growing symmetrically but
            // only the unclipped half of the growth counts toward the target, so
            // reaching it requires twice the missing height.
            viewportSizeInPixels.height = max(targetHeight, 2 * targetHeight - maxUnclippedHeight).rounded(.down)
        } else if let maxAspectRatio, aspectRatio > maxAspectRatio {
            // The widest window-centered viewport whose left edge is still inside
            // the aspect-ratio area, and likewise for the right edge.
            let maxWidthBeforeLeftClips = fullWindowSizeInPixels.width - 2 * aspectRatioAreaInPixels.left
            let maxWidthBeforeRightClips = 2 * aspectRatioAreaInPixels.right - fullWindowSizeInPixels.width
            // The widest window-centered viewport that lies entirely inside the
            // aspect-ratio area; beyond it, the nearest edge clips the viewport.
            let maxUnclippedWidth = min(maxWidthBeforeLeftClips, maxWidthBeforeRightClips)
            let targetWidth = aspectRatioAreaInPixels.height * maxAspectRatio
            // Past maxUnclippedWidth the viewport keeps growing symmetrically but
            // only the unclipped half of the growth counts toward the target, so
            // reaching it requires twice the missing width.
            viewportSizeInPixels.width = max(targetWidth, 2 * targetWidth - maxUnclippedWidth).rounded(.down)
        }

        let viewportOriginInPixels = Point(
            x: ((fullWindowSizeInPixels.width - viewportSizeInPixels.width) / 2).rounded(),
            y: ((fullWindowSizeInPixels.height - viewportSizeInPixels.height) / 2).rounded()
        )

        isBoxed = viewportSizeInPixels != fullWindowSizeInPixels
        viewportInPixels = SDL_Rect(
            x: Int32(viewportOriginInPixels.x),
            y: Int32(viewportOriginInPixels.y),
            w: Int32(viewportSizeInPixels.width),
            h: Int32(viewportSizeInPixels.height)
        )

        let viewportOrigin = viewportOriginInPixels / displayScale
        let viewportSize = viewportSizeInPixels / displayScale
        viewport = Rect(origin: viewportOrigin, size: viewportSize)
        
        // The safe area (inside the viewport) can be empty when the safe area lies entirely in the bars.
        if let s = fullSafeArea.formIntersection(viewport), s.width > 0, s.height > 0 {
            safeArea = s.translated(by: -viewportOrigin)
        } else {
            safeArea = .zero
        }
    }
}

// MARK: - Scene Transitions

extension Director {
    /// The scenes involved in an in-flight transition.
    private struct ActiveTransition {
        let transitionScene: Scene
        let sourceScene: Scene
        let targetScene: Scene
    }
    
    /// Present a new scene, replacing the currently presenting scene.
    /// - Parameters:
    ///     - scene: The new scene to present, or nil to stop presenting the current scene.
    ///     - transition: The optional transition to use between the old and new scene. Ignored if either is nil.
    /// - Note: Can be called from `onEnter()`, but not from `onExitTransitionDidStart()` or `onExit()`, as another
    ///   scene is already being presented.
    public func presentScene(_ scene: Scene?, transition: Transition? = nil) {
        guard !isLeavingScene else {
            fatalError("Can't present a scene from onExitTransitionDidStart() or onExit(), as another one is being presented")
        }

        // If a transition is still animating, finalize it immediately so transitions never
        // overlap. Overlapping transition scenes leave the render queue holding nodes from two
        // different trees, which trips Node.isBefore's `rootNode` assertion (and corrupts render
        // order in release builds).
        finalizeActiveTransition()

        if transition != nil, let scene, scene === self.scene {
            logWarn("The scene is already presented, so the transition to it was ignored")
            return
        }

        if let transition, let sourceScene = self.scene, let targetScene = scene {
            let transitionScene = Scene()

            sourceScene.name = "Source"
            transitionScene.addChild(sourceScene)
            leaveScene { sourceScene.onExitTransitionDidStartRecursive() }

            targetScene.name = "Target"
            transitionScene.addChild(targetScene)

            self.scene = transitionScene

            transitionScene.renderQueue = renderQueue
            activeTransition = ActiveTransition(
                transitionScene: transitionScene,
                sourceScene: sourceScene,
                targetScene: targetScene
            )

            targetScene.onEnterRecursive(renderQueue)

            // The target scene can present another scene when it enters.
            guard activeTransition?.transitionScene === transitionScene else { return }

            let action = transition.start(from: sourceScene, to: targetScene, in: transitionScene)
            transitionScene.run(action) { [weak self] in
                self?.finalizeActiveTransition()
            }
        } else {
            if let sourceScene = self.scene {
                leaveScene {
                    sourceScene.onExitTransitionDidStartRecursive()
                    sourceScene.onExitRecursive()
                }
            }

            self.scene = scene

            if let targetScene = scene {
                targetScene.onEnterRecursive(renderQueue)

                // The target scene can present another scene when it enters.
                guard self.scene === targetScene else { return }
                targetScene.onEnterTransitionDidFinishRecursive()
            }
        }
    }
    
    private func leaveScene(_ callbacks: () -> Void) {
        isLeavingScene = true
        defer { isLeavingScene = false }
        callbacks()
    }

    /// Completes the in-flight transition immediately, if any, snapping to its end state.
    ///
    /// Runs the same cleanup as the transition's natural completion: the source scene leaves the
    /// hierarchy and render queue, the target scene is snapped to the canonical presented state and
    /// becomes the presented scene, and the temporary transition scene (and its still-running
    /// action) is discarded. Safe to call when no transition is active. Idempotent: clearing
    /// `activeTransition` first guarantees the cleanup runs exactly once whether triggered by the
    /// action finishing or by a new `presentScene`.
    private func finalizeActiveTransition() {
        guard let active = activeTransition else { return }
        activeTransition = nil
        
        let transitionScene = active.transitionScene
        leaveScene { active.sourceScene.removeFromParent() }
        active.targetScene.removeFromHierarchy()
        let remainingChildren = transitionScene.children.filter {
            $0 !== active.sourceScene && $0 !== active.targetScene
        }
        transitionScene.removeChildren(in: remainingChildren)
        // Stop the transition action so the detached transition scene (and the scenes its action
        // closure captures) can be released, even when finalized before the action completes.
        transitionScene.removeAllActions()
        
        // Snap the incoming scene to the canonical presented state (origin, identity scale/rotation,
        // full opacity, visible). Transitions animate these scene-level properties, so when one is
        // finalized before its action finishes the scene would otherwise be left mid-slide, faded,
        // or hidden — and a subsequent transition would animate from that broken state. Mirrors
        // cocos2d's `-[CCTransitionScene finish]`. On natural completion the action has already
        // reached these values, so this is a no-op. Descendants keep their relative transforms.
        let target = active.targetScene
        target.position = .zero
        target.zRotation = 0
        target.scale = .identity
        target.alpha = 1
        target.isHidden = false
        
        self.scene = target
        target.onEnterTransitionDidFinishRecursive()
    }
}

// MARK: - FPS Counter

private let fpsUpdateInterval: Double = 0.1

/// The point size of the FPS overlay text.
private let fpsFontPointSize: Double = 16

/// The inset of the FPS overlay from the top-left corner of the safe area, in points.
private let fpsMargin: Double = 8

/// The color of the FPS overlay text, chosen to stay legible over most backgrounds.
private let fpsColor = Color(red: 0, green: 1, blue: 0, alpha: 1)

extension Director {
    private func updateFramesPerSecond() {
        framesSinceLastFpsUpdate += 1
        deltaTimeSinceLastFpsUpdate += deltaTime

        if deltaTimeSinceLastFpsUpdate > fpsUpdateInterval {
            framesPerSecond = Double(framesSinceLastFpsUpdate) / deltaTimeSinceLastFpsUpdate
            framesSinceLastFpsUpdate = 0
            deltaTimeSinceLastFpsUpdate = 0
        }
    }

    /// Draws the FPS overlay on top of the current frame. The label is not part of the scene
    /// graph, so its render components are submitted directly with the label's own transform.
    private func renderFps() {
        let label = fpsLabel ?? makeFpsLabel()

        // `text` only rebuilds the glyph texture when the rounded value actually changes, so
        // setting it every frame is cheap (the value itself updates at most every fpsUpdateInterval).
        label.text = String(format: "%.0f FPS", framesPerSecond)

        // Bind to a local so the existential opens into the generic `render`.
        let renderer: any Renderer = renderer
        for component in label.renderComponents {
            component.render(
                with: renderer,
                worldTransform: label.worldTransform,
                inheritedAlpha: label.inheritedAlpha
            )
        }
    }

    /// Builds the FPS overlay label from the engine's embedded font.
    private func makeFpsLabel() -> LabelNode {
        // Open the font at a size multiplied by the display scale and shrink the node by the
        // same factor, so the glyph texture is rendered at native pixel density (crisp on
        // high-DPI displays) while still occupying `fpsFontPointSize` points on screen.
        let font = TTFFont.fpsFont(size: Float(fpsFontPointSize * displayScale))
        let label = LabelNode(ttfFont: font)
        label.position = safeArea.origin + Point(x: fpsMargin, y: fpsMargin)
        label.text = "0 FPS"
        label.anchorPoint = .zero
        label.color = fpsColor
        label.setScale(1.0 / displayScale)
        fpsLabel = label
        return label
    }
}

/// do/catch block around a throwing callback, returning either SDL_APP_CONTINUE
/// on success, or logging and returning SDL_APP_FAILURE on error.
public func doCatch(_ callback: () throws -> Void) -> SDL_AppResult {
    do {
        try callback()
        return SDL_APP_CONTINUE
    } catch {
        logError("\(error)")
        return SDL_APP_FAILURE
    }
}

fileprivate extension SDL_WindowFlags {
    static let highPixelDensity: UInt64 = 0x0000000000002000
    static let metal: UInt64 = 0x0000000020000000
    static let resizable: UInt64 = 0x0000000000000020
}
