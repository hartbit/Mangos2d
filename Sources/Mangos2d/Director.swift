import Foundation
import SDL
import SDLImage
import SDLTTF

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
    public private(set) var windowSize: Size = .zero

    /// The size of the window in pixels.
    public private(set) var windowSizeInPixels: Size = .zero
    
    /// The display scale.
    public private(set) var displayScale: Float = 1

    /// The currently presented scene.
    public private(set) var scene: Scene?

    private var window: OpaquePointer!
    internal var renderer: SDLRenderer!
    private var counterFrequency: Double = 0
    private var lastCounter: Uint64 = 0
    private var deltaTime: TimeInterval = 0
    private var framesSinceLastFpsUpdate: UInt64 = 0
    private var deltaTimeSinceLastFpsUpdate: TimeInterval = 0

    private init() {}
}

public extension Director {
    /// Function to call on the Director at SDL_AppInit.
    func initialize(
        appName: String,
        appVersion: String,
        appIdentifier: String,
        windowWidth: Int32 = 0,
        windowHeight: Int32 = 0
    ) throws {
        try! sdlCall(SDL_SetAppMetadata(appName, appVersion, appIdentifier))
        try! sdlCall(SDL_Init(SDL_INIT_VIDEO))
        try! sdlCall(TTF_Init())

        let windowFlags: SDL_WindowFlags = .highPixelDensity
        var rendererPtr: OpaquePointer!
        try sdlCall(SDL_CreateWindowAndRenderer(appName, windowWidth, windowHeight, windowFlags, &window, &rendererPtr))
        renderer = SDLRenderer(rendererPtr)

        var width: Int32 = 0
        var height: Int32 = 0
        try sdlCall(SDL_GetWindowSize(window, &width, &height))
        windowSize = Size(width: Double(width), height: Double(height))

        var widthInPixels: Int32 = 0
        var heightInPixels: Int32 = 0
        try sdlCall(SDL_GetWindowSizeInPixels(window, &widthInPixels, &heightInPixels))
        windowSizeInPixels = Size(width: Double(widthInPixels), height: Double(heightInPixels))

        let display = try sdlCall(SDL_GetDisplayForWindow(window))
        displayScale = try sdlCall(SDL_GetDisplayContentScale(display))

        try sdlCall(SDL_ShowWindow(window))
        renderer.setVSync(interval: 1)
        
        counterFrequency = Double(SDL_GetPerformanceFrequency())
    }
    
    /// Function to call on the Director at SDL_AppIterate.
    func iterate() throws {
        updateDeltaTime()
        updateFramesPerSecond()
        
        guard !isPaused else {
            return
        }

        if let scene {
            scene.update(deltaTime: deltaTime)
            scene.render(with: renderer)
        }

        if showsFps {
            displayFps()
        }
    }
    
    /// Function to call on the Director at SDL_AppEvent.
    func event(_ event: UnsafeMutablePointer<SDL_Event>?) throws {
    }
    
    /// Function to call on the Director at SDL_AppQuit.
    func quit() {
        renderer = nil
        
        if window != nil {
            SDL_DestroyWindow(window)
        }

        SDL_Quit()
    }
    
    /// Present a new scene, replacing the currently presenting scene.
    /// - Parameters:
    ///     - scene: The new scene to present, or nil to stop presenting the current scene.
    ///     - transition: The optional transition to use between the old and new scene.
    func presentScene(_ scene: Scene?, transition: Transition? = nil) {
        if let currentScene = self.scene, let newScene = scene {
            for child in currentScene.children {
                if child.survivesSceneTransition {
                    child.move(toParent: newScene)
                }
            }
        }

        if let transition, let sourceScene = self.scene, let targetScene = scene {
            let transitionScene = Scene()
            
            sourceScene.name = "Source"
            transitionScene.addChild(sourceScene)
            sourceScene.onExitTransitionDidStart()

            targetScene.name = "Target"
            transitionScene.addChild(targetScene)
            targetScene.onEnter()

            self.scene = transitionScene

            let action = transition.start(from: sourceScene, to: targetScene, in: transitionScene)
            transitionScene.run(action) {
                sourceScene.removeFromParent()
                sourceScene.onExit()
                self.scene = targetScene
                targetScene.removeFromParent()
                targetScene.onEnterTransitionDidFinish()
            }
        } else {
            if let sourceScene = self.scene {
                sourceScene.onExitTransitionDidStart()
                sourceScene.onExit()
            }

            self.scene = scene

            if let targetScene = scene {
                targetScene.onEnter()
                targetScene.onEnterTransitionDidFinish()
            }
        }
    }
}

private let fpsUpdateInterval: Double = 0.1

private extension Director {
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
            
            if showsFps {
                log("FPS: \(framesPerSecond)")
            }
        }
    }
    
    func displayFps() {
    }
}

public func doCatch(_ callback: () throws -> Void) -> SDL_AppResult {
    do {
        try callback()
        return SDL_APP_CONTINUE
    } catch {
        log("Error: \(error.localizedDescription)")
        return SDL_APP_FAILURE
    }
}

fileprivate extension SDL_WindowFlags {
    static let highPixelDensity: UInt64 = 0x0000000000002000
    static let metal: UInt64 = 0x0000000020000000
}
