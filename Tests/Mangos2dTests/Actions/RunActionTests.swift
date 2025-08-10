import Testing
@testable import Mangos2d
import Foundation

@MainActor
struct RunActionTests {
    @Test func hasZeroDuration() async throws {
        let action = Action.run { }
        
        #expect(action.duration == 0.0)
    }
    
    @Test func executesCallbackOnFirstUpdate() async throws {
        let node = Node()
        var executed = false
        
        let action = Action.run { executed = true }
        
        node.run(action, withKey: "test")
        #expect(!executed) // Not executed until update is called
        
        node.update(deltaTime: 0.1)
        #expect(executed)
    }
    
    @Test func executesCallbackOnlyOnce() async throws {
        let node = Node()
        var executionCount = 0
        
        let action = Action.run { executionCount += 1 }
        
        node.run(action, withKey: "test")
        
        node.update(deltaTime: 0.1)
        #expect(executionCount == 1)
        
        node.update(deltaTime: 0.1)
        #expect(executionCount == 1) // Should not execute again
    }
    
    @Test func executesWithAnyDeltaTime() async throws {
        let node = Node()
        var executed = false
        
        let action = Action.run { executed = true }
        
        node.run(action)
        
        // Should execute regardless of delta time
        node.update(deltaTime: 0.0)
        #expect(executed)
    }
}
