import Testing
@testable import Mangos2d
import Foundation
import Numerics

@MainActor
struct SequenceActionTests {
    @Test func durationSumOfActionDurations() async throws {
        let action1 = Action(TestAction(), duration: 1.0)
        let action2 = Action(TestAction(), duration: 2.0)
        let action3 = Action(TestAction(), duration: 0.5)
        
        let sequence = Action.sequence([action1, action2, action3])
        
        #expect(sequence.duration == 3.5) // 1.0 + 2.0 + 0.5
    }
    
    // Exit tests aren't available on Android.
    #if !os(Android)
    @Test func failsPreconditionWithEmptyActionArray() async throws {
        await #expect(processExitsWith: .failure) {
            await MainActor.run {
                _ = Action.sequence([])
            }
        }
    }
    #endif
    
    @Test func executesFirstActionOnStart() async throws {
        let node = Node()
        var action1Started = false
        var action2Started = false
        
        let action1 = Action(TestAction(onStart: { action1Started = true }), duration: 1.0)
        let action2 = Action(TestAction(onStart: { action2Started = true }), duration: 1.0)
        let sequence = Action.sequence([action1, action2])
        
        node.run(sequence)
        
        #expect(action1Started)
        #expect(!action2Started)
    }
    
    @Test func executesActionsInSequentialOrder() async throws {
        let node = Node()
        var executionOrder: [Int] = []
        
        let action1 = Action(TestAction(onUpdate: { _ in executionOrder.append(1) }), duration: 0.1)
        let action2 = Action(TestAction(onUpdate: { _ in executionOrder.append(2) }), duration: 0.1)
        let action3 = Action(TestAction(onUpdate: { _ in executionOrder.append(3) }), duration: 0.1)
        let sequence = Action.sequence([action1, action2, action3])
        
        node.run(sequence)
        
        // Execute the full sequence
        node.update(deltaTime: 0.3)
        
        #expect(executionOrder == [1, 2, 3])
    }
    
    @Test func updatesCurrentActionCorrectly() async throws {
        let node = Node()
        var action1UpdateCount = 0
        var action2UpdateCount = 0
        
        let action1 = Action(TestAction(onUpdate: { _ in action1UpdateCount += 1 }), duration: 0.2)
        let action2 = Action(TestAction(onUpdate: { _ in action2UpdateCount += 1 }), duration: 0.2)
        let sequence = Action.sequence([action1, action2])
        
        node.run(sequence)
        
        // First update - should only update action1
        node.update(deltaTime: 0.1)
        #expect(action1UpdateCount == 1)
        #expect(action2UpdateCount == 0)
        
        // Second update - should finish action1 and start action2
        node.update(deltaTime: 0.1)
        #expect(action1UpdateCount == 2)
        #expect(action2UpdateCount == 1)
        
        // Third update - should only update action2
        node.update(deltaTime: 0.1)
        #expect(action1UpdateCount == 2)
        #expect(action2UpdateCount == 2)
    }
    
    @Test func handlesZeroDurationActions() async throws {
        let node = Node()
        var executionOrder: [Int] = []
        
        let action1 = Action(TestAction(onUpdate: { _ in executionOrder.append(1) }), duration: 0.0)
        let action2 = Action(TestAction(onUpdate: { _ in executionOrder.append(2) }), duration: 0.1)
        let action3 = Action(TestAction(onUpdate: { _ in executionOrder.append(3) }), duration: 0.0)
        let sequence = Action.sequence([action1, action2, action3])
        
        node.run(sequence)
        node.update(deltaTime: 0.1)
        
        #expect(executionOrder == [1, 2, 3])
    }
    
    @Test func calculatesRemainingDeltaTimeCorrectly() async throws {
        let node = Node()
        var receivedDeltaTimes: [TimeInterval] = []

        let action1 = Action(TestAction(onUpdate: { dt in receivedDeltaTimes.append(dt) }), duration: 0.1)
        let action2 = Action(TestAction(onUpdate: { dt in receivedDeltaTimes.append(dt) }), duration: 0.1)
        let sequence = Action.sequence([action1, action2])
        
        node.run(sequence)
        
        // Update with delta time larger than first action duration
        node.update(deltaTime: 0.15)
        
        #expect(receivedDeltaTimes.count == 2)
        #expect(receivedDeltaTimes[0].isApproximatelyEqual(to: 0.15)) // Full duration for action1
        #expect(receivedDeltaTimes[1].isApproximatelyEqual(to: 0.05)) // Remaining time for action2
    }
    
    @Test func sequenceCompletesAfterAllActions() async throws {
        let node = Node()
        
        let action1 = Action(TestAction(), duration: 0.1)
        let action2 = Action(TestAction(), duration: 0.1)
        let sequence = Action.sequence([action1, action2])
        
        node.run(sequence, withKey: "sequence")
        #expect(node.hasActions())
        
        // Complete the entire sequence
        node.update(deltaTime: 0.2)
        
        #expect(!node.hasActions())
    }
    
    @Test func doesNotSkipActionsWhenPreviousActionIsLonger() async throws {
        let node = Node()
        var secondRan = false
        var thirdRan = false

        let action = Action.sequence([
            .wait(forDuration: 2.0),
            .wait(forDuration: 1.0),
            .run { secondRan = true },
            .run { thirdRan = true },
        ])
        node.run(action)

        // Complete the first wait
        node.update(deltaTime: 2.0)
        #expect(secondRan == false, "Should not skip past the second wait")
        #expect(thirdRan == false)

        // Complete the second wait
        node.update(deltaTime: 1.0)
        #expect(secondRan == true)
        #expect(thirdRan == true)
    }

    @Test func handlesNestedSequences() async throws {
        let node = Node()
        var executionOrder: [Int] = []
        
        let innerAction1 = Action.run { executionOrder.append(1) }
        let innerAction2 = Action.run { executionOrder.append(2) }
        let innerSequence = Action.sequence([innerAction1, innerAction2])
        
        let outerAction = Action.run { executionOrder.append(3) }
        let outerSequence = Action.sequence([innerSequence, outerAction])
        
        node.run(outerSequence)
        node.update(deltaTime: 0.1)
        
        #expect(executionOrder == [1, 2, 3])
    }
}
