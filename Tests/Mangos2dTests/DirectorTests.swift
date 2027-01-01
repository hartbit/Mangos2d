import Testing
import Foundation
import Mockable
import SDL
@testable import Mangos2d

@Suite(.mockingSDL)
@MainActor
struct DirectorTests {
    @MainActor
    struct PresentSceneTests {
        init() {
            Matcher.register(Scene.self, match: { $0 === $1 })
            Director.shared.presentScene(nil)
        }

        enum Callback: Equatable {
            case onEnter
            case onEnterTransitionDidFinish
            case onExitTransitionDidStart
            case onExit
        }

        /// Mock scene that tracks callback invocations for testing
        private class MockScene: Scene {
            var callbacks: [Callback] = []
            
            override func onEnter() {
                super.onEnter()
                callbacks.append(.onEnter)
            }
            
            override func onEnterTransitionDidFinish() {
                super.onEnterTransitionDidFinish()
                callbacks.append(.onEnterTransitionDidFinish)
            }
            
            override func onExitTransitionDidStart() {
                super.onExitTransitionDidStart()
                callbacks.append(.onExitTransitionDidStart)
            }
            
            override func onExit() {
                super.onExit()
                callbacks.append(.onExit)
            }
        }
        
        @Test
        func withTransition_currentSceneIsLeftAlone() throws {
            let scene = MockScene()
            Director.shared.presentScene(scene)
            scene.callbacks = []

            Director.shared.presentScene(scene, transition: Transition(MockTypedTransition()))

            #expect(Director.shared.scene === scene)
            #expect(!Director.shared.isTransitioning)
            #expect(scene.parent == nil)
            #expect(scene.callbacks.isEmpty)
        }

        @Test
        func withoutTransition_firstScene() throws {
            let director = Director.shared
            let scene = MockScene()
            
            // Present first scene (no previous scene)
            director.presentScene(scene)
            
            // Verify director has the scene
            #expect(director.scene === scene)
            
            // Verify correct callback order for first scene
            #expect(scene.callbacks == [.onEnter, .onEnterTransitionDidFinish])
        }
        
        @Test
        func withoutTransition_replacingExistingScene() throws {
            let director = Director.shared
            let oldScene = MockScene()
            let newScene = MockScene()
            
            // Set up initial scene
            director.presentScene(oldScene)
            oldScene.callbacks.removeAll() // Clear setup callbacks
            
            // Present new scene to replace old one
            director.presentScene(newScene)
            
            // Verify director has the new scene
            #expect(director.scene === newScene)
            
            // Verify old scene received exit callbacks
            #expect(oldScene.callbacks == [.onExitTransitionDidStart, .onExit])

            // Verify new scene received enter callbacks
            #expect(newScene.callbacks == [.onEnter, .onEnterTransitionDidFinish])
        }
        
        @Test
        func withoutTransition_nilScene() throws {
            let director = Director.shared
            let scene = MockScene()
            
            // Set up initial scene
            director.presentScene(scene)
            scene.callbacks.removeAll() // Clear setup callbacks
            
            // Present nil to remove current scene
            director.presentScene(nil)
            
            // Verify no scene is presented
            #expect(director.scene == nil)
            
            // Verify scene received exit callbacks
            #expect(scene.callbacks == [.onExitTransitionDidStart, .onExit])
        }

        @Test
        func withTransition_firstScene() throws {
            let director = Director.shared
            let scene = MockScene()
            let typedTransition = MockTypedTransition()
            let transition = Transition(typedTransition)
            given(typedTransition).start(from: .any, to: .any, in: .any).willReturn(.run {})

            // Present first scene (no previous scene)
            director.presentScene(scene, transition: transition)

            // Verify director has the scene
            #expect(director.scene === scene)

            // Verify correct callback order for first scene
            #expect(scene.callbacks == [.onEnter, .onEnterTransitionDidFinish])
        }

        @Test
        func withTransition_replacingExistingScene() throws {
            let director = Director.shared
            let sourceScene = MockScene()
            let targetScene = MockScene()
            let typedTransition = MockTypedTransition()
            var actionCalled = false
            given(typedTransition).start(from: .any, to: .any, in: .any).willReturn(.run {
                actionCalled = true
            })
            let transition = Transition(typedTransition)

            // Set up source scene
            director.presentScene(sourceScene)
            sourceScene.callbacks.removeAll() // Clear setup callbacks
            
            // Present target scene with transition
            director.presentScene(targetScene, transition: transition)
            
            // Verify transition was started
            let transitionScene = director.scene!
            verify(typedTransition).start(from: .value(sourceScene), to: .value(targetScene), in: .value(transitionScene)).called(1)

            // Verify director has transition scene temporarily.
            #expect(transitionScene.children.count == 2)
            #expect(transitionScene.children[0] === sourceScene)
            #expect(sourceScene.name == "Source")
            #expect(transitionScene.children[1] === targetScene)
            #expect(targetScene.name == "Target")

            // Verify source scene callbacks (before transition completes)
            #expect(sourceScene.callbacks == [.onExitTransitionDidStart])

            // Verify target scene callbacks (before transition completes)
            #expect(targetScene.callbacks == [.onEnter])

            sourceScene.callbacks.removeAll()
            targetScene.callbacks.removeAll()
            transitionScene.update(deltaTime: 2)

            #expect(actionCalled)

            // Verify active scene is now targetScene.
            #expect(director.scene === targetScene)

            // Verify source scene callbacks (after transition completes)
            #expect(sourceScene.callbacks == [.onExit])

            // Verify target scene callbacks (after transition completes)
            #expect(targetScene.callbacks == [.onEnterTransitionDidFinish])
        }

        @Test
        func withTransition_nilScene() throws {
            let director = Director.shared
            let scene = MockScene()
            let typedTransition = MockTypedTransition()
            let transition = Transition(typedTransition)
            given(typedTransition).start(from: .any, to: .any, in: .any).willReturn(.run {})

            // Set up initial scene
            director.presentScene(scene)
            scene.callbacks.removeAll() // Clear setup callbacks

            // Present nil to remove current scene
            director.presentScene(nil, transition: transition)

            // Verify no scene is presented
            #expect(director.scene == nil)

            // Verify scene received exit callbacks
            #expect(scene.callbacks == [.onExitTransitionDidStart, .onExit])
        }
    }

    /// Verifies the engine persists preferences synchronously at the OS lifecycle points where the
    /// process may be frozen or killed, so games don't have to wire this up themselves. This is the
    /// only reliable persistence path on Android, where the debounced async save never runs once
    /// the engine stops iterating (the @MainActor executor is the no-longer-pumped SDL thread).
    @MainActor
    struct LifecycleSaveTests {
        init() {
            given(mockSDL).getPrefPath(org: .any, app: .any)
                .willReturn("/mock/pref/path/")
            given(mockSDL).getPathInfo(at: .any)
                .willReturn(nil)
            given(mockSDL).loadFile(at: .any)
                .willReturn(Data("{}".utf8))
            given(mockSDL).saveFile(data: .any, at: .any)
                .willProduce { _, _ in }
            given(mockSDL).renamePath(.any, to: .any)
                .willProduce { _, _ in }
        }

        /// Dispatches a bare lifecycle event (no payload) through the Director.
        private func dispatch(_ type: SDL_EventType) throws {
            var event = SDL_Event()
            event.type = type.rawValue
            try Director.shared.event(&event)
        }

        /// Ensures the shared preferences singleton exists, then clears the mock so we only count
        /// the writes triggered by the code under test (singleton creation itself never saves, but
        /// it may read, and it happens at most once across the whole test process).
        private func primeSharedPreferences() {
            _ = UserPreferences.standard
            mockSDL.reset()
            given(mockSDL).saveFile(data: .any, at: .any)
                .willProduce { _, _ in }
            given(mockSDL).renamePath(.any, to: .any)
                .willProduce { _, _ in }
        }

        @Test("Backgrounding saves preferences to disk")
        func willEnterBackgroundSaves() throws {
            primeSharedPreferences()
            UserPreferences.standard.set(true, forKey: "changed")

            try dispatch(SDL_EVENT_WILL_ENTER_BACKGROUND)

            verify(mockSDL).saveFile(data: .any, at: .any).called(1)
        }

        @Test("Termination saves preferences to disk")
        func terminatingSaves() throws {
            primeSharedPreferences()
            UserPreferences.standard.set(true, forKey: "changed")

            try dispatch(SDL_EVENT_TERMINATING)

            verify(mockSDL).saveFile(data: .any, at: .any).called(1)
        }

        @Test("Ordinary events do not save preferences")
        func unrelatedEventDoesNotSave() throws {
            primeSharedPreferences()

            try dispatch(SDL_EVENT_FINGER_MOTION)

            verify(mockSDL).saveFile(data: .any, at: .any).called(0)
        }
    }

    /// Regression coverage for the intermittent `assert(rootNode === other.rootNode)` crash in
    /// `Node.isBefore(_:)` (called from `RenderQueue`).
    ///
    /// The crash happened when a *second* scene transition was started before the first one
    /// finished animating — e.g. a player tapping a second menu button while a fade/push was still
    /// in flight. The first transition's completion handler detached its target scene
    /// (`parent = nil`) while deliberately leaving it in the shared render queue
    /// (`removeFromHierarchy()`) and overwrote `director.scene`, while the
    /// second transition's target was still parented under the second transition scene and also in
    /// the queue. The render queue then held renderable nodes from two different trees, and the next
    /// render pass that compared two such nodes (a z-position tie) tripped the assertion — randomly.
    ///
    /// The fix makes `presentScene(_:transition:)` finalize any in-flight transition before starting
    /// a new one, so transitions never overlap and every node in the render queue shares one root.
    @MainActor
    struct OverlappingTransitionTests {
        init() {
            Matcher.register(Scene.self, match: { $0 === $1 })
            Director.shared.presentScene(nil)
        }

        /// A transition whose action is a simple wait, so its completion handler only
        /// fires once `duration` seconds have been driven through `update(deltaTime:)`.
        private func makeWaitTransition(duration: Double) -> Transition {
            let typed = MockTypedTransition()
            given(typed).start(from: .any, to: .any, in: .any).willReturn(.wait(forDuration: duration))
            return Transition(typed)
        }

        @Test("Starting a transition while one is in flight finalizes the first instead of stacking transition scenes")
        func overlappingTransitionsKeepRenderQueueConsistent() throws {
            let director = Director.shared

            // Each scene owns one renderable node so the render queue is populated.
            // RectNode is a texture-less RenderableNode, so no SDL texture is needed.
            let sceneA = Scene()
            let renderA = RectNode(size: Size(width: 10, height: 10))
            sceneA.addChild(renderA)

            let sceneB = Scene()
            let renderB = RectNode(size: Size(width: 10, height: 10))
            sceneB.addChild(renderB)

            let sceneC = Scene()
            let renderC = RectNode(size: Size(width: 10, height: 10))
            sceneC.addChild(renderC)

            // Present A (no transition): renderA is now queued, rooted at sceneA.
            director.presentScene(sceneA)
            #expect(!director.isTransitioning)
            #expect(renderA.rootNode === sceneA)

            // Transition 1: A -> B. The director wraps both scenes in a temporary transition
            // scene (TS1) with a 1s action. renderA and renderB are now both queued under TS1.
            director.presentScene(sceneB, transition: makeWaitTransition(duration: 1))
            #expect(director.isTransitioning)
            let transitionScene1 = director.scene!
            #expect(renderA.rootNode === transitionScene1)
            #expect(renderB.rootNode === transitionScene1)

            // Transition 2 starts *before* transition 1 completes: B -> C. The director finalizes
            // transition 1 first (sceneA leaves the queue, sceneB becomes the new source) and then
            // starts a fresh transition into a second transition scene (TS2). At no point does the
            // queue hold nodes from two different trees.
            director.presentScene(sceneC, transition: makeWaitTransition(duration: 100))
            #expect(director.isTransitioning)
            let transitionScene2 = director.scene!
            #expect(transitionScene2 !== transitionScene1)

            // Transition 1 was fast-forwarded: renderA has left the queue, while renderB and renderC
            // are both queued under the *same* root (TS2). The invariant that Node.isBefore asserts
            // (`rootNode === other.rootNode`) holds, so the next render pass cannot trip it.
            #expect(renderA.renderQueue == nil)
            #expect(renderB.renderQueue != nil)
            #expect(renderC.renderQueue != nil)
            #expect(renderB.rootNode === transitionScene2)
            #expect(renderC.rootNode === transitionScene2)
            #expect(renderB.rootNode === renderC.rootNode)

            // Completing transition 2 settles cleanly on sceneC.
            director.scene?.update(deltaTime: 150)
            #expect(!director.isTransitioning)
            #expect(director.scene === sceneC)
            #expect(renderB.renderQueue == nil)
            #expect(renderC.renderQueue != nil)
            #expect(renderC.rootNode === sceneC)
        }

        @Test("New touches are suppressed while a transition is animating")
        func suppressesNewTouchesDuringTransition() {
            let director = Director.shared
            director.viewport = Rect(origin: .zero, size: Size(width: 100, height: 100))
            let dispatcher = EventDispatcher()

            // A full-window interactive responder that counts touch-began events.
            let responder = TouchSpyNode(size: Size(width: 100, height: 100))
            responder.isUserInteractionEnabled = true
            responder.position = Point(x: 50, y: 50)

            let scene = Scene()
            scene.addChild(responder)
            director.presentScene(scene)

            func dispatchFingerDown() {
                var event = SDL_Event()
                event.tfinger = SDL_TouchFingerEvent(
                    type: SDL_EVENT_FINGER_DOWN,
                    reserved: 0,
                    timestamp: 1,
                    touchID: 0,
                    fingerID: 1,
                    x: 0.5,
                    y: 0.5,
                    dx: 0,
                    dy: 0,
                    pressure: 1,
                    windowID: 0
                )
                event.type = SDL_EVENT_FINGER_DOWN.rawValue
                dispatcher.dispatchEvent(&event)
            }

            // Outside of a transition, a finger-down reaches the responder.
            #expect(!director.isTransitioning)
            dispatchFingerDown()
            #expect(responder.beganCount == 1)

            // Start a transition; the responder's scene is now the transition source and would
            // still be hit-tested without the guard.
            director.presentScene(Scene(), transition: makeWaitTransition(duration: 100))
            #expect(director.isTransitioning)

            // While transitioning, the finger-down is dropped before hit-testing.
            dispatchFingerDown()
            #expect(responder.beganCount == 1)
        }

        @Test("Finalizing a transition early snaps the target scene back to a clean visual state")
        func interruptedTransitionResetsTargetSceneVisualState() throws {
            let director = Director.shared
            let sceneA = Scene()
            let sceneB = Scene()
            let sceneC = Scene()

            director.presentScene(sceneA)

            // Start a transition into sceneB, then dirty sceneB's scene-level properties the way a
            // half-finished push/fade/rotate transition would leave them mid-animation.
            director.presentScene(sceneB, transition: makeWaitTransition(duration: 100))
            sceneB.position = Point(x: 50, y: -30)
            sceneB.zRotation = 1.2
            sceneB.scale = Scale(x: 2, y: 0.5)
            sceneB.alpha = 0.3
            sceneB.isHidden = true

            // Presenting another scene finalizes the first transition. sceneB becomes the source of
            // the new transition and must be back in the canonical presented state, so the second
            // transition animates from a clean starting point.
            director.presentScene(sceneC, transition: makeWaitTransition(duration: 100))
            #expect(sceneB.position == .zero)
            #expect(sceneB.zRotation == 0)
            #expect(sceneB.scale == .identity)
            #expect(sceneB.alpha == 1)
            #expect(!sceneB.isHidden)
        }

        @Test("Interrupting a fade transition does not hand off a permanently hidden scene")
        func interruptedFadeTransitionLeavesTargetVisible() throws {
            let director = Director.shared
            let sceneA = Scene()
            let sceneB = Scene()
            let sceneC = Scene()

            director.presentScene(sceneA)

            // .fade hides the target scene until the half-way point of the animation.
            director.presentScene(sceneB, transition: .fade(through: .black, duration: 100))
            #expect(sceneB.isHidden)

            // Interrupting the fade before its half-way point would otherwise leave sceneB hidden
            // forever; finalizing must restore its visibility.
            director.presentScene(sceneC, transition: .fade(through: .black, duration: 100))
            #expect(!sceneB.isHidden)
        }
    }
}

/// An interactive renderable node that records how many touch-began events it receives.
private final class TouchSpyNode: RectNode, Responder {
    var beganCount = 0
    func touchBegan(_ touch: Touch) { beganCount += 1 }
    func touchMoved(_ touch: Touch) {}
    func touchCancelled(_ touch: Touch) {}
    func touchEnded(_ touch: Touch) {}
}

// Exit tests aren't available on Android.
#if !os(Android)
struct PresentSceneMisuseTests {
    private final class RedirectingScene: Scene {
        override func onExit() {
            super.onExit()
            Director.shared.presentScene(Scene())
        }
    }

    @Test
    func crashesWhenPresentingFromOnExit() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) { @MainActor in
            Director.shared.presentScene(RedirectingScene())
            Director.shared.presentScene(Scene())
        }
        expectMessage("Can't present a scene from onExitTransitionDidStart() or onExit()", in: result)
    }
}
#endif
