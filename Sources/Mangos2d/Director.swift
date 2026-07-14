import Foundation
import SDL
import SDLImage
import SDLTTF
import SDLMixer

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
    public internal(set) var windowSize: Size = .zero

    /// The display scale.
    public internal(set) var displayScale: Double = 1

    /// The safe area of the window in points, accounting for system UI like notches and status bars.
    public var safeArea: Rect {
        var rect = SDL_Rect()
        SDL_GetWindowSafeArea(window, &rect)
        // Android returns pixel coordinates, iOS returns point coordinates.
        #if os(Android)
        let scale = displayScale
        #else
        let scale = 1.0
        #endif
        return Rect(
            origin: Point(x: Double(rect.x) / scale, y: Double(rect.y) / scale),
            size: Size(width: Double(rect.w) / scale, height: Double(rect.h) / scale)
        )
    }

    /// The currently presented scene.
    public private(set) var scene: Scene?

    /// Whether a scene transition is currently animating.
    ///
    /// While `true`, the engine suppresses new touch-began events so users cannot trigger
    /// overlapping transitions by tapping during the animation. Derived from `activeTransition`.
    internal var isTransitioning: Bool { activeTransition != nil }

    internal var orgName: String = ""
    internal var appName: String = ""

    /// The queue of nodes to render.
    private let renderQueue = RenderQueue()

    /// The in-flight scene transition, if any. Retained so the transition can be finalized
    /// immediately when a new scene is presented before the transition completes, which keeps
    /// transitions from overlapping and leaving the render queue with nodes from two trees.
    private var activeTransition: ActiveTransition?

    private var window: OpaquePointer!
    internal var renderer: SDLRenderer!
    private var counterFrequency: Double = 0
    private var lastCounter: Uint64 = 0
    private var deltaTime: TimeInterval = 0
    private var framesSinceLastFpsUpdate: UInt64 = 0
    private var deltaTimeSinceLastFpsUpdate: TimeInterval = 0
    private let eventDispatcher = EventDispatcher()
    private var pendingScreenshotPath: String?

    /// The debug FPS overlay label, created lazily the first time the counter is drawn.
    private var fpsLabel: LabelNode?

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

    private init() {}
}

public extension Director {
    /// Function to call on the Director at SDL_AppInit.
    func initialize(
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

        try! sdlCall(SDL_SetAppMetadata(appName, appVersion, appIdentifier))
        try! sdlCall(SDL_Init(SDL_INIT_VIDEO | SDL_INIT_AUDIO))
        try! sdlCall(TTF_Init())
        try! sdlCall(MIX_Init())

        let windowFlags: SDL_WindowFlags = .highPixelDensity
        var rendererPtr: OpaquePointer!
        try sdlCall(SDL_CreateWindowAndRenderer(appName, windowWidth, windowHeight, windowFlags, &window, &rendererPtr))
        renderer = SDLRenderer(rendererPtr)

        var pixelWidth: Int32 = 0
        var pixelHeight: Int32 = 0
        try sdlCall(SDL_GetWindowSizeInPixels(window, &pixelWidth, &pixelHeight))
        displayScale = Double(try sdlCall(SDL_GetWindowDisplayScale(window)))
        windowSize = Size(width: Double(pixelWidth) / displayScale, height: Double(pixelHeight) / displayScale)

        try sdlCall(SDL_ShowWindow(window))
        renderer.setVSync(interval: 1)

        counterFrequency = Double(SDL_GetPerformanceFrequency())
    }

    /// Function to call on the Director at SDL_AppIterate.
    func iterate() throws {
        // Run any @MainActor jobs queued for the SDL thread. No-op off Android.
        drainSDLMainExecutor()

        updateDeltaTime()
        updateFramesPerSecond()

        guard !isPaused else {
            return
        }

        if let scene {
            scene.update(deltaTime: deltaTime)

            // Render the scene's background color.
            renderer.setDrawColor(scene.backgroundColor)
            renderer.clear()

            renderQueue.render(with: renderer)

            if showsFps {
                renderFps()
            }

            if let path = pendingScreenshotPath {
                try captureScreenshot(to: path)
                pendingScreenshotPath = nil
            }

            renderer.present()
        }
    }

    /// Function to call on the Director at SDL_AppEvent.
    func event(_ event: UnsafeMutablePointer<SDL_Event>) throws {
        eventDispatcher.dispatchEvent(event)

        // Persist preferences synchronously when the OS is about to background or terminate the
        // app. The process can be frozen or killed before the debounced write lands, and once the
        // engine stops iterating there is no guarantee an async save will run (on Android the
        // @MainActor executor is the SDL thread, which is no longer pumped), so a synchronous
        // save is the only reliable way to get last-moment state to disk. Saving after
        // dispatch lets game handlers record any final state first.
        switch SDL_EventType(rawValue: event.pointee.type) {
        case SDL_EVENT_WILL_ENTER_BACKGROUND, SDL_EVENT_TERMINATING:
            UserPreferences.standard.save()
        default:
            break
        }
    }

    /// Function to call on the Director at SDL_AppQuit.
    func quit() {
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

    /// Queues a screenshot of the current frame's render target. The capture runs inside the next
    /// `iterate()` between the render pass and the present call, so the pixels reflect exactly what
    /// is about to be shown on screen.
    /// - Parameter path: Absolute path to the output PNG file.
    func requestScreenshot(to path: String) {
        pendingScreenshotPath = path
    }

    /// Posts a quit event, triggering a clean shutdown through `SDL_AppQuit`.
    func requestQuit() {
        var event = SDL_Event()
        event.type = SDL_EVENT_QUIT.rawValue
        _ = SDL_PushEvent(&event)
    }

    /// Returns a path inside the app's writable preferences directory, creating it if needed.
    /// - Parameter subdirectory: The name of the subdirectory to ensure exists.
    /// - Returns: The absolute path to the subdirectory, with a trailing separator.
    func writableSubdirectory(_ subdirectory: String) throws -> String {
        let path = sdl.getPrefPath(org: orgName, app: appName) + subdirectory
        try sdl.createDirectory(at: path)
        return path
    }

    /// Present a new scene, replacing the currently presenting scene.
    /// - Parameters:
    ///     - scene: The new scene to present, or nil to stop presenting the current scene.
    ///     - transition: The optional transition to use between the old and new scene.
    func presentScene(_ scene: Scene?, transition: Transition? = nil) {
        // If a transition is still animating, finalize it immediately so transitions never
        // overlap. Overlapping transition scenes leave the render queue holding nodes from two
        // different trees, which trips Node.isBefore's `rootNode` assertion (and corrupts render
        // order in release builds).
        finalizeActiveTransition()

        if let transition, let sourceScene = self.scene, let targetScene = scene {
            let transitionScene = Scene()

            sourceScene.name = "Source"
            transitionScene.addChild(sourceScene)
            sourceScene.onExitTransitionDidStartRecursive()

            targetScene.name = "Target"
            transitionScene.addChild(targetScene)
            targetScene.onEnterRecursive(renderQueue)

            self.scene = transitionScene

            transitionScene.renderQueue = renderQueue
            activeTransition = ActiveTransition(
                transitionScene: transitionScene,
                sourceScene: sourceScene,
                targetScene: targetScene
            )

            let action = transition.start(from: sourceScene, to: targetScene, in: transitionScene)
            transitionScene.run(action) { [weak self] in
                self?.finalizeActiveTransition()
            }
        } else {
            if let sourceScene = self.scene {
                sourceScene.onExitTransitionDidStartRecursive()
                sourceScene.onExitRecursive()
            }

            self.scene = scene

            if let targetScene = scene {
                targetScene.onEnterRecursive(renderQueue)
                targetScene.onEnterTransitionDidFinishRecursive()
            }
        }
    }
}

private let fpsUpdateInterval: Double = 0.1

/// The point size of the FPS overlay text.
private let fpsFontPointSize: Double = 16

/// The inset of the FPS overlay from the top-left corner of the safe area, in points.
private let fpsMargin: Double = 8

/// The color of the FPS overlay text, chosen to stay legible over most backgrounds.
private let fpsColor = Color(red: 0, green: 1, blue: 0, alpha: 1)

private extension Director {
    /// The scenes involved in an in-flight transition.
    struct ActiveTransition {
        let transitionScene: Scene
        let sourceScene: Scene
        let targetScene: Scene
    }

    /// Completes the in-flight transition immediately, if any, snapping to its end state.
    ///
    /// Runs the same cleanup as the transition's natural completion: the source scene leaves the
    /// hierarchy and render queue, the target scene is snapped to the canonical presented state and
    /// becomes the presented scene, and the temporary transition scene (and its still-running
    /// action) is discarded. Safe to call when no transition is active. Idempotent: clearing
    /// `activeTransition` first guarantees the cleanup runs exactly once whether triggered by the
    /// action finishing or by a new `presentScene`.
    func finalizeActiveTransition() {
        guard let active = activeTransition else { return }
        activeTransition = nil

        let transitionScene = active.transitionScene
        active.sourceScene.removeFromParent()
        active.targetScene.removeFromHierarchy(onExitDisabled: true)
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

    func captureScreenshot(to path: String) throws {
        let surface = try sdlCall(SDL_RenderReadPixels(renderer.renderer, nil))
        defer { SDL_DestroySurface(surface) }
        try sdlCall(IMG_SavePNG(surface, path))
    }

    func updateDeltaTime() {
        let now = SDL_GetPerformanceCounter()

        // For the first frame, set an inital delta of 1/60th of a second.
        if lastCounter == 0 {
            deltaTime = 1.0 / 60.0
        } else {
            deltaTime = Double(now - lastCounter) / counterFrequency
        }

        lastCounter = now
    }

    func updateFramesPerSecond() {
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
    func renderFps() {
        let label = fpsLabel ?? makeFpsLabel()

        // `text` only rebuilds the glyph texture when the rounded value actually changes, so
        // setting it every frame is cheap (the value itself updates at most every fpsUpdateInterval).
        label.text = String(format: "%.0f FPS", framesPerSecond)

        for component in label.renderComponents {
            component.render(
                with: renderer,
                worldTransform: label.worldTransform,
                inheritedAlpha: label.inheritedAlpha
            )
        }
    }

    /// Builds the FPS overlay label from the engine's embedded font.
    func makeFpsLabel() -> LabelNode {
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

public func doCatch(_ callback: () throws -> Void) -> SDL_AppResult {
    do {
        try callback()
        return SDL_APP_CONTINUE
    } catch {
        logError(error.localizedDescription)
        return SDL_APP_FAILURE
    }
}

fileprivate extension SDL_WindowFlags {
    static let highPixelDensity: UInt64 = 0x0000000000002000
    static let metal: UInt64 = 0x0000000020000000
}
