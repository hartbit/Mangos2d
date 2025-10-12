import Testing
import Mockable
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
            let transition = Transition(typedTransition, duration: 1)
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
            let transition = Transition(typedTransition, duration: 1)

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
            let transition = Transition(typedTransition, duration: 1)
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
}
