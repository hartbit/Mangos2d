import Testing
@testable import Mangos2d
import Foundation
import Numerics

struct NodeTests {
    @MainActor
    struct RootNodeTests {
        @Test func returnsSelfWhenNodeHasNoParent() async throws {
            let node = Node()
            
            #expect(node.rootNode === node)
        }
        
        @Test func returnsParentWhenNodeHasOneParent() async throws {
            let parent = Node()
            let child = Node()
            
            parent.addChild(child)
            
            #expect(child.rootNode === parent)
            #expect(parent.rootNode === parent)
        }
        
        @Test func returnsRootInDeepHierarchy() async throws {
            let root = Node()
            let level1 = Node()
            let level2 = Node()
            let level3 = Node()
            
            root.addChild(level1)
            level1.addChild(level2)
            level2.addChild(level3)
            
            #expect(root.rootNode === root)
            #expect(level1.rootNode === root)
            #expect(level2.rootNode === root)
            #expect(level3.rootNode === root)
        }
        
        @Test func updatesWhenNodeMovesToNewParent() async throws {
            let originalRoot = Node()
            let newRoot = Node()
            let child = Node()
            
            originalRoot.addChild(child)
            #expect(child.rootNode === originalRoot)
            
            child.move(toParent: newRoot)
            #expect(child.rootNode === newRoot)
        }
        
        @Test func updatesWhenNodeRemovedFromParent() async throws {
            let parent = Node()
            let child = Node()
            
            parent.addChild(child)
            #expect(child.rootNode === parent)
            
            child.removeFromParent()
            #expect(child.rootNode === child)
        }
        
        @Test func consistentAcrossSiblings() async throws {
            let root = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            
            root.addChild(child1)
            root.addChild(child2)
            root.addChild(child3)
            
            #expect(child1.rootNode === root)
            #expect(child2.rootNode === root)
            #expect(child3.rootNode === root)
            #expect(child1.rootNode === child2.rootNode)
            #expect(child2.rootNode === child3.rootNode)
        }
        
        @Test func worksInComplexTreeStructure() async throws {
            let root = Node()
            let branch1 = Node()
            let branch2 = Node()
            let leaf1a = Node()
            let leaf1b = Node()
            let leaf2a = Node()
            let deepLeaf = Node()
            
            root.addChild(branch1)
            root.addChild(branch2)
            branch1.addChild(leaf1a)
            branch1.addChild(leaf1b)
            branch2.addChild(leaf2a)
            leaf2a.addChild(deepLeaf)
            
            let allNodes = [root, branch1, branch2, leaf1a, leaf1b, leaf2a, deepLeaf]
            
            for node in allNodes {
                #expect(node.rootNode === root)
            }
        }
        
        @Test func updatesAfterSubtreeTransfer() async throws {
            let originalRoot = Node()
            let newRoot = Node()
            let subtreeRoot = Node()
            let subtreeChild = Node()
            
            originalRoot.addChild(subtreeRoot)
            subtreeRoot.addChild(subtreeChild)
            
            #expect(subtreeRoot.rootNode === originalRoot)
            #expect(subtreeChild.rootNode === originalRoot)
            
            subtreeRoot.move(toParent: newRoot)
            
            #expect(subtreeRoot.rootNode === newRoot)
            #expect(subtreeChild.rootNode === newRoot)
        }
    }

    @MainActor
    struct AddChildTests {
        @Test func addsNodeToChildrenArray() async throws {
            let parent = Node()
            let child = Node()
            
            #expect(parent.children.isEmpty)
            
            parent.addChild(child)
            
            #expect(parent.children.count == 1)
            #expect(parent.children[0] === child)
        }
        
        @Test func setsParentReference() async throws {
            let parent = Node()
            let child = Node()
            
            parent.addChild(child)
            
            #expect(child.rootNode === parent)
        }
        
        @Test func appendsToEndOfChildrenArray() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            
            #expect(parent.children.count == 3)
            #expect(parent.children[0] === child1)
            #expect(parent.children[1] === child2)
            #expect(parent.children[2] === child3)
        }
        
        // Exit tests aren't available on Android.
        #if !os(Android)
        @Test func failsPreconditionWhenNodeAlreadyHasParent() async throws {
            await #expect(processExitsWith: .failure) {
                let parent1 = await Node()
                let parent2 = await Node()
                let child = await Node()
                await parent1.addChild(child)
                await parent2.addChild(child)
            }
        }
        #endif
        
        @Test func createsCorrectHierarchy() async throws {
            let grandparent = Node()
            let parent = Node()
            let child = Node()
            
            grandparent.addChild(parent)
            parent.addChild(child)
            
            #expect(child.rootNode === grandparent)
            #expect(parent.rootNode === grandparent)
            #expect(grandparent.children.count == 1)
            #expect(parent.children.count == 1)
            #expect(grandparent.children[0] === parent)
            #expect(parent.children[0] === child)
        }
        
        // Exit tests aren't available on Android.
        #if !os(Android)
        @Test func failsPreconditionWhenAddingToSelf() async throws {
            await #expect(processExitsWith: .failure) {
                let node = await Node()
                await node.addChild(node)
            }
        }
        
        @Test func failsPreconditionWhenCreatingCycle() async throws {
            await #expect(processExitsWith: .failure) {
                let parent = await Node()
                let child = await Node()

                await parent.addChild(child)
                await child.addChild(parent)
            }
        }
        #endif
    }

    @MainActor
    struct RemoveFromParentTests {
        init() {
            Director.shared.presentScene(nil)
        }

        @Test func removesNodeFromParentChildrenArray() async throws {
            let parent = Node()
            let child = Node()
            
            parent.addChild(child)
            #expect(parent.children.count == 1)
            #expect(parent.children[0] === child)
            
            child.removeFromParent()
            
            #expect(parent.children.isEmpty)
        }
        
        @Test func clearsParentReference() async throws {
            let parent = Node()
            let child = Node()
            
            parent.addChild(child)
            #expect(child.rootNode === parent)
            
            child.removeFromParent()
            
            #expect(child.rootNode === child)
        }
        
        @Test func removesCorrectChildFromMultipleSiblings() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            
            #expect(parent.children.count == 3)
            
            child2.removeFromParent()
            
            #expect(parent.children.count == 2)
            #expect(parent.children[0] === child1)
            #expect(parent.children[1] === child3)
            #expect(child2.rootNode === child2)
        }
        
        @Test func doesNothingWhenNodeHasNoParent() async throws {
            let node = Node()
            
            #expect(node.rootNode === node)
            
            // Should not crash or cause issues
            node.removeFromParent()
            
            #expect(node.rootNode === node)
        }
        
        @Test func removesEntireSubtree() async throws {
            let root = Node()
            let parent = Node()
            let child = Node()
            let grandchild = Node()
            
            root.addChild(parent)
            parent.addChild(child)
            child.addChild(grandchild)
            
            #expect(parent.rootNode === root)
            #expect(child.rootNode === root)
            #expect(grandchild.rootNode === root)
            
            parent.removeFromParent()
            
            #expect(root.children.isEmpty)
            #expect(parent.rootNode === parent)
            #expect(child.rootNode === parent)
            #expect(grandchild.rootNode === parent)
        }
        
        @Test func updatesRootNodeAfterRemoval() async throws {
            let originalRoot = Node()
            let subtree = Node()
            let leaf = Node()
            
            originalRoot.addChild(subtree)
            subtree.addChild(leaf)
            
            #expect(subtree.rootNode === originalRoot)
            #expect(leaf.rootNode === originalRoot)
            
            subtree.removeFromParent()
            
            #expect(subtree.rootNode === subtree)
            #expect(leaf.rootNode === subtree)
        }
        
        @Test func canReAddNodeAfterRemoval() async throws {
            let parent1 = Node()
            let parent2 = Node()
            let child = Node()
            
            parent1.addChild(child)
            #expect(child.rootNode === parent1)
            
            child.removeFromParent()
            #expect(child.rootNode === child)
            
            parent2.addChild(child)
            #expect(child.rootNode === parent2)
            #expect(parent2.children.count == 1)
            #expect(parent1.children.isEmpty)
        }
        
        @Test func callsOnExitWhenRemovedFromActiveScene() async throws {
            class TestNode: Node {
                var onExitCallCount = 0
                
                override func onExit() {
                    onExitCallCount += 1
                    super.onExit()
                }
            }

            let scene = Scene()
            let parent = TestNode()
            let child = TestNode()
            let grandchild = TestNode()

            scene.addChild(parent)
            parent.addChild(child)
            child.addChild(grandchild)
            Director.shared.presentScene(scene)

            // Still no exit calls
            #expect(parent.onExitCallCount == 0)
            #expect(child.onExitCallCount == 0)
            #expect(grandchild.onExitCallCount == 0)
            
            // Remove child from parent - should call onExit on child and grandchild only
            child.removeFromParent()
            
            // Parent should not have onExit called, but child and grandchild should
            #expect(parent.onExitCallCount == 0)
            #expect(child.onExitCallCount == 1)
            #expect(grandchild.onExitCallCount == 1)
        }

    }

    @MainActor
    struct InsertChildTests {
        init() {
            Director.shared.presentScene(nil)
        }

        @Test func insertsNodeAtCorrectIndex() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            
            parent.addChild(child1)
            parent.addChild(child3)
            
            #expect(parent.children.count == 2)
            #expect(parent.children[0] === child1)
            #expect(parent.children[1] === child3)
            
            parent.insertChild(child2, at: 1)
            
            #expect(parent.children.count == 3)
            #expect(parent.children[0] === child1)
            #expect(parent.children[1] === child2)
            #expect(parent.children[2] === child3)
        }
        
        @Test func insertsAtBeginning() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            
            parent.addChild(child2)
            parent.addChild(child3)
            
            parent.insertChild(child1, at: 0)
            
            #expect(parent.children.count == 3)
            #expect(parent.children[0] === child1)
            #expect(parent.children[1] === child2)
            #expect(parent.children[2] === child3)
        }
        
        @Test func insertsAtEnd() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            
            parent.addChild(child1)
            parent.addChild(child2)
            
            parent.insertChild(child3, at: 2)
            
            #expect(parent.children.count == 3)
            #expect(parent.children[0] === child1)
            #expect(parent.children[1] === child2)
            #expect(parent.children[2] === child3)
        }
        
        @Test func setsParentReference() async throws {
            let parent = Node()
            let child = Node()
            
            #expect(child.rootNode === child)
            
            parent.insertChild(child, at: 0)
            
            #expect(child.rootNode === parent)
        }
        
        @Test func insertsIntoEmptyParent() async throws {
            let parent = Node()
            let child = Node()
            
            #expect(parent.children.isEmpty)
            
            parent.insertChild(child, at: 0)
            
            #expect(parent.children.count == 1)
            #expect(parent.children[0] === child)
            #expect(child.rootNode === parent)
        }
        
        // Exit tests aren't available on Android.
        #if !os(Android)
        @Test func failsPreconditionWhenNodeAlreadyHasParent() async throws {
            await #expect(processExitsWith: .failure) {
                let parent1 = await Node()
                let parent2 = await Node()
                let child = await Node()

                await parent1.addChild(child)
                await parent2.insertChild(child, at: 0)
            }
        }
        
        @Test func failsPreconditionWhenInsertingToSelf() async throws {
            await #expect(processExitsWith: .failure) {
                let node = await Node()
                await node.insertChild(node, at: 0)
            }
        }
        
        @Test func failsPreconditionWhenCreatingCycle() async throws {
            await #expect(processExitsWith: .failure) {
                let parent = await Node()
                let child = await Node()

                await parent.addChild(child)
                await child.insertChild(parent, at: 0)
            }
        }
        #endif
        
        @Test func maintainsOrderAfterMultipleInsertions() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            let child4 = Node()
            let child5 = Node()
            
            child1.name = "first"
            child2.name = "second"
            child3.name = "third"
            child4.name = "fourth"
            child5.name = "fifth"
            
            // Insert in non-sequential order
            parent.insertChild(child3, at: 0)  // [third]
            parent.insertChild(child1, at: 0)  // [first, third]
            parent.insertChild(child5, at: 2)  // [first, third, fifth]
            parent.insertChild(child2, at: 1)  // [first, second, third, fifth]
            parent.insertChild(child4, at: 3)  // [first, second, third, fourth, fifth]
            
            #expect(parent.children.count == 5)
            #expect(parent.children[0].name == "first")
            #expect(parent.children[1].name == "second")
            #expect(parent.children[2].name == "third")
            #expect(parent.children[3].name == "fourth")
            #expect(parent.children[4].name == "fifth")
        }
        
        @Test func createsCorrectHierarchy() async throws {
            let grandparent = Node()
            let parent = Node()
            let child = Node()
            
            grandparent.insertChild(parent, at: 0)
            parent.insertChild(child, at: 0)
            
            #expect(child.rootNode === grandparent)
            #expect(parent.rootNode === grandparent)
            #expect(grandparent.children.count == 1)
            #expect(parent.children.count == 1)
            #expect(grandparent.children[0] === parent)
            #expect(parent.children[0] === child)
        }
        
        @Test func insertsIntoComplexHierarchy() async throws {
            let root = Node()
            let branch1 = Node()
            let branch2 = Node()
            let leaf1 = Node()
            let leaf2 = Node()
            let newLeaf = Node()
            
            root.addChild(branch1)
            root.addChild(branch2)
            branch1.addChild(leaf1)
            branch1.addChild(leaf2)
            
            branch1.insertChild(newLeaf, at: 1)
            
            #expect(branch1.children.count == 3)
            #expect(branch1.children[0] === leaf1)
            #expect(branch1.children[1] === newLeaf)
            #expect(branch1.children[2] === leaf2)
            #expect(newLeaf.rootNode === root)
        }
        
        @Test func callsOnEnterWhenInsertedIntoActiveScene() async throws {
            class TestNode: Node {
                var onEnterCallCount = 0
                
                override func onEnter() {
                    onEnterCallCount += 1
                    super.onEnter()
                }
            }

            let scene = Scene()
            let parent = TestNode()
            let child = TestNode()
            let grandchild = TestNode()

            scene.addChild(parent)
            child.addChild(grandchild)
            
            // Initially no enter calls should have been made
            #expect(parent.onEnterCallCount == 0)
            #expect(child.onEnterCallCount == 0)
            #expect(grandchild.onEnterCallCount == 0)
            
            Director.shared.presentScene(scene)

            // Only parent should have onEnter called so far
            #expect(parent.onEnterCallCount == 1)
            #expect(child.onEnterCallCount == 0)
            #expect(grandchild.onEnterCallCount == 0)
            
            // Insert child into active parent - should call onEnter on child and grandchild
            parent.insertChild(child, at: 0)
            
            // Now child and grandchild should have onEnter called
            #expect(parent.onEnterCallCount == 1)
            #expect(child.onEnterCallCount == 1)
            #expect(grandchild.onEnterCallCount == 1)
        }

        @Test func childAddedDuringOnEnterIsNotEnteredTwice() async throws {
            class ParentNode: Node {
                let dynamicChild = ChildNode()

                override func onEnter() {
                    super.onEnter()
                    addChild(dynamicChild)
                }
            }

            class ChildNode: Node {
                var onEnterCallCount = 0

                override func onEnter() {
                    super.onEnter()
                    onEnterCallCount += 1
                }
            }

            let scene = Scene()
            let parent = ParentNode()
            scene.addChild(parent)

            Director.shared.presentScene(scene)

            #expect(parent.dynamicChild.onEnterCallCount == 1)
        }
    }

    @MainActor
    struct RemoveAllChildrenTests {
        init() {
            Director.shared.presentScene(nil)
        }

        @Test func removesAllChildrenFromParent() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            
            #expect(parent.children.count == 3)
            
            parent.removeAllChildren()
            
            #expect(parent.children.isEmpty)
        }
        
        @Test func clearsParentReferencesFromAllChildren() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            
            #expect(child1.rootNode === parent)
            #expect(child2.rootNode === parent)
            #expect(child3.rootNode === parent)
            
            parent.removeAllChildren()
            
            #expect(child1.rootNode === child1)
            #expect(child2.rootNode === child2)
            #expect(child3.rootNode === child3)
        }
        
        @Test func doesNothingWhenParentHasNoChildren() async throws {
            let parent = Node()
            
            #expect(parent.children.isEmpty)
            
            // Should not crash or cause issues
            parent.removeAllChildren()
            
            #expect(parent.children.isEmpty)
        }
        
        @Test func canAddNewChildrenAfterRemoveAll() async throws {
            let parent = Node()
            let oldChild1 = Node()
            let oldChild2 = Node()
            let newChild1 = Node()
            let newChild2 = Node()
            
            parent.addChild(oldChild1)
            parent.addChild(oldChild2)
            #expect(parent.children.count == 2)
            
            parent.removeAllChildren()
            #expect(parent.children.isEmpty)
            
            parent.addChild(newChild1)
            parent.addChild(newChild2)
            
            #expect(parent.children.count == 2)
            #expect(parent.children[0] === newChild1)
            #expect(parent.children[1] === newChild2)
            #expect(newChild1.rootNode === parent)
            #expect(newChild2.rootNode === parent)
        }
        
        @Test func callsOnExitWhenRemovedFromActiveScene() async throws {
            class TestNode: Node {
                var onExitCallCount = 0
                
                override func onExit() {
                    onExitCallCount += 1
                    super.onExit()
                }
            }

            let scene = Scene()
            let parent = TestNode()
            let child1 = TestNode()
            let child2 = TestNode()
            let grandchild1 = TestNode()
            let grandchild2 = TestNode()

            scene.addChild(parent)
            parent.addChild(child1)
            parent.addChild(child2)
            child1.addChild(grandchild1)
            child2.addChild(grandchild2)
            
            // Initially no exit calls should have been made
            #expect(parent.onExitCallCount == 0)
            #expect(child1.onExitCallCount == 0)
            #expect(child2.onExitCallCount == 0)
            #expect(grandchild1.onExitCallCount == 0)
            #expect(grandchild2.onExitCallCount == 0)
            
            Director.shared.presentScene(scene)

            // Still no exit calls
            #expect(parent.onExitCallCount == 0)
            #expect(child1.onExitCallCount == 0)
            #expect(child2.onExitCallCount == 0)
            #expect(grandchild1.onExitCallCount == 0)
            #expect(grandchild2.onExitCallCount == 0)
            
            // Remove all children - should call onExit on all children and grandchildren
            parent.removeAllChildren()
            
            // Parent should not have onExit called, but all children and grandchildren should
            #expect(parent.onExitCallCount == 0)
            #expect(child1.onExitCallCount == 1)
            #expect(child2.onExitCallCount == 1)
            #expect(grandchild1.onExitCallCount == 1)
            #expect(grandchild2.onExitCallCount == 1)
        }
        
        @Test func maintainsParentStateAfterRemoval() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            
            parent.name = "parent"
            parent.alpha = 0.5
            parent.isHidden = true
            
            parent.addChild(child1)
            parent.addChild(child2)
            
            parent.removeAllChildren()
            
            // Parent properties should be unchanged
            #expect(parent.name == "parent")
            #expect(parent.alpha == 0.5)
            #expect(parent.isHidden == true)
            #expect(parent.children.isEmpty)
        }
        
        @Test func worksWithSingleChild() async throws {
            let parent = Node()
            let child = Node()
            
            parent.addChild(child)
            #expect(parent.children.count == 1)
            #expect(child.rootNode === parent)
            
            parent.removeAllChildren()
            
            #expect(parent.children.isEmpty)
            #expect(child.rootNode === child)
        }
    }

    @MainActor
    struct RemoveChildrenTests {
        init() {
            Director.shared.presentScene(nil)
        }

        @Test func removesSpecifiedChildrenFromParent() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            let child4 = Node()
            
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            parent.addChild(child4)
            
            #expect(parent.children.count == 4)
            
            parent.removeChildren(in: [child2, child4])
            
            #expect(parent.children.count == 2)
            #expect(parent.children[0] === child1)
            #expect(parent.children[1] === child3)
        }
        
        @Test func clearsParentReferencesFromRemovedChildren() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            
            #expect(child1.rootNode === parent)
            #expect(child2.rootNode === parent)
            #expect(child3.rootNode === parent)
            
            parent.removeChildren(in: [child1, child3])
            
            #expect(child1.rootNode === child1)
            #expect(child2.rootNode === parent)
            #expect(child3.rootNode === child3)
        }
        
        @Test func doesNothingWithEmptyArray() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            
            parent.addChild(child1)
            parent.addChild(child2)
            
            #expect(parent.children.count == 2)
            
            parent.removeChildren(in: [])
            
            #expect(parent.children.count == 2)
            #expect(parent.children[0] === child1)
            #expect(parent.children[1] === child2)
        }
        
        @Test func ignoresChildrenNotInParent() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let unrelatedChild = Node()
            
            parent.addChild(child1)
            parent.addChild(child2)
            
            #expect(parent.children.count == 2)
            
            // Should not crash when trying to remove a child that's not in parent
            parent.removeChildren(in: [child1, unrelatedChild])
            
            #expect(parent.children.count == 1)
            #expect(parent.children[0] === child2)
            #expect(child1.rootNode === child1)
            #expect(unrelatedChild.rootNode === unrelatedChild)
        }
        
        @Test func removesAllSpecifiedChildren() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            
            #expect(parent.children.count == 3)
            
            parent.removeChildren(in: [child1, child2, child3])
            
            #expect(parent.children.isEmpty)
            #expect(child1.rootNode === child1)
            #expect(child2.rootNode === child2)
            #expect(child3.rootNode === child3)
        }
        
        @Test func maintainsOrderOfRemainingChildren() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            let child4 = Node()
            let child5 = Node()
            
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            parent.addChild(child4)
            parent.addChild(child5)
            
            // Remove non-consecutive children
            parent.removeChildren(in: [child2, child4])
            
            #expect(parent.children.count == 3)
            #expect(parent.children[0] === child1)
            #expect(parent.children[1] === child3)
            #expect(parent.children[2] === child5)
        }
        
        @Test func handlesDuplicatesInRemovalArray() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            
            #expect(parent.children.count == 3)
            
            // Include the same child multiple times in removal array
            parent.removeChildren(in: [child2, child2, child2])
            
            #expect(parent.children.count == 2)
            #expect(parent.children[0] === child1)
            #expect(parent.children[1] === child3)
            #expect(child2.rootNode === child2)
        }
        
        @Test func removesSubtreesWithTheirHierarchies() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let grandchild1 = Node()
            let grandchild2 = Node()
            let greatGrandchild = Node()
            
            parent.addChild(child1)
            parent.addChild(child2)
            child1.addChild(grandchild1)
            child2.addChild(grandchild2)
            grandchild2.addChild(greatGrandchild)
            
            #expect(parent.children.count == 2)
            #expect(child1.children.count == 1)
            #expect(child2.children.count == 1)
            #expect(grandchild2.children.count == 1)
            
            parent.removeChildren(in: [child2])
            
            #expect(parent.children.count == 1)
            #expect(parent.children[0] === child1)
            
            // Removed subtree should maintain its internal hierarchy
            #expect(child2.children.count == 1)
            #expect(grandchild2.children.count == 1)
            #expect(child2.rootNode === child2)
            #expect(grandchild2.rootNode === child2)
            #expect(greatGrandchild.rootNode === child2)
        }
        
        @Test func callsOnExitWhenRemovedFromActiveScene() async throws {
            class TestNode: Node {
                var onExitCallCount = 0
                
                override func onExit() {
                    onExitCallCount += 1
                    super.onExit()
                }
            }

            let scene = Scene()
            let parent = TestNode()
            let child1 = TestNode()
            let child2 = TestNode()
            let child3 = TestNode()
            let grandchild1 = TestNode()
            let grandchild2 = TestNode()

            scene.addChild(parent)
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            child1.addChild(grandchild1)
            child2.addChild(grandchild2)
            
            // Initially no exit calls should have been made
            #expect(parent.onExitCallCount == 0)
            #expect(child1.onExitCallCount == 0)
            #expect(child2.onExitCallCount == 0)
            #expect(child3.onExitCallCount == 0)
            #expect(grandchild1.onExitCallCount == 0)
            #expect(grandchild2.onExitCallCount == 0)
            
            Director.shared.presentScene(scene)

            // Still no exit calls
            #expect(parent.onExitCallCount == 0)
            #expect(child1.onExitCallCount == 0)
            #expect(child2.onExitCallCount == 0)
            #expect(child3.onExitCallCount == 0)
            #expect(grandchild1.onExitCallCount == 0)
            #expect(grandchild2.onExitCallCount == 0)
            
            // Remove specific children - should call onExit on removed children and their descendants
            parent.removeChildren(in: [child1, child3])
            
            // Parent and child2 should not have onExit called
            #expect(parent.onExitCallCount == 0)
            #expect(child2.onExitCallCount == 0)
            #expect(grandchild2.onExitCallCount == 0)
            
            // Removed children and their descendants should have onExit called
            #expect(child1.onExitCallCount == 1)
            #expect(child3.onExitCallCount == 1)
            #expect(grandchild1.onExitCallCount == 1)
        }
        
        @Test func canReAddRemovedChildren() async throws {
            let parent1 = Node()
            let parent2 = Node()
            let child1 = Node()
            let child2 = Node()
            
            parent1.addChild(child1)
            parent1.addChild(child2)
            
            #expect(parent1.children.count == 2)
            #expect(child1.rootNode === parent1)
            #expect(child2.rootNode === parent1)
            
            parent1.removeChildren(in: [child1])
            
            #expect(parent1.children.count == 1)
            #expect(parent1.children[0] === child2)
            #expect(child1.rootNode === child1)
            
            // Should be able to add to a different parent
            parent2.addChild(child1)
            
            #expect(parent2.children.count == 1)
            #expect(parent2.children[0] === child1)
            #expect(child1.rootNode === parent2)
        }
    }

    @MainActor
    struct InParentHierarchyTests {
        @Test func returnsFalseWhenNodeHasNoParent() async throws {
            let node1 = Node()
            let node2 = Node()
            
            #expect(!node1.inParentHierarchy(of: node2))
            #expect(!node2.inParentHierarchy(of: node1))
        }
        
        @Test func returnsTrueWhenDirectParent() async throws {
            let parent = Node()
            let child = Node()
            
            parent.addChild(child)
            
            #expect(child.inParentHierarchy(of: parent))
            #expect(!parent.inParentHierarchy(of: child))
        }
        
        @Test func returnsTrueWhenGrandparent() async throws {
            let grandparent = Node()
            let parent = Node()
            let child = Node()
            
            grandparent.addChild(parent)
            parent.addChild(child)
            
            #expect(child.inParentHierarchy(of: grandparent))
            #expect(child.inParentHierarchy(of: parent))
            #expect(parent.inParentHierarchy(of: grandparent))
            #expect(!grandparent.inParentHierarchy(of: child))
            #expect(!parent.inParentHierarchy(of: child))
            #expect(!grandparent.inParentHierarchy(of: parent))
        }
        
        @Test func returnsFalseForSiblings() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            
            #expect(!child1.inParentHierarchy(of: child2))
            #expect(!child1.inParentHierarchy(of: child3))
            #expect(!child2.inParentHierarchy(of: child1))
            #expect(!child2.inParentHierarchy(of: child3))
            #expect(!child3.inParentHierarchy(of: child1))
            #expect(!child3.inParentHierarchy(of: child2))
        }
        
        @Test func returnsFalseForSelf() async throws {
            let node = Node()
            
            #expect(!node.inParentHierarchy(of: node))
        }
        
        @Test func returnsFalseForUnrelatedNodes() async throws {
            let tree1Root = Node()
            let tree1Child = Node()
            let tree2Root = Node()
            let tree2Child = Node()
            
            tree1Root.addChild(tree1Child)
            tree2Root.addChild(tree2Child)
            
            #expect(!tree1Child.inParentHierarchy(of: tree2Root))
            #expect(!tree1Child.inParentHierarchy(of: tree2Child))
            #expect(!tree2Child.inParentHierarchy(of: tree1Root))
            #expect(!tree2Child.inParentHierarchy(of: tree1Child))
        }
        
        @Test func updatesAfterHierarchyChanges() async throws {
            let originalParent = Node()
            let newParent = Node()
            let child = Node()
            let grandchild = Node()
            
            originalParent.addChild(child)
            child.addChild(grandchild)
            
            #expect(child.inParentHierarchy(of: originalParent))
            #expect(grandchild.inParentHierarchy(of: originalParent))
            #expect(grandchild.inParentHierarchy(of: child))
            #expect(!child.inParentHierarchy(of: newParent))
            #expect(!grandchild.inParentHierarchy(of: newParent))
            
            // Move child to new parent
            child.move(toParent: newParent)
            
            #expect(!child.inParentHierarchy(of: originalParent))
            #expect(!grandchild.inParentHierarchy(of: originalParent))
            #expect(child.inParentHierarchy(of: newParent))
            #expect(grandchild.inParentHierarchy(of: newParent))
            #expect(grandchild.inParentHierarchy(of: child))
        }
        
        @Test func updatesAfterRemoval() async throws {
            let root = Node()
            let parent = Node()
            let child = Node()
            
            root.addChild(parent)
            parent.addChild(child)
            
            #expect(parent.inParentHierarchy(of: root))
            #expect(child.inParentHierarchy(of: root))
            #expect(child.inParentHierarchy(of: parent))
            
            // Remove parent from root
            parent.removeFromParent()
            
            #expect(!parent.inParentHierarchy(of: root))
            #expect(!child.inParentHierarchy(of: root))
            #expect(child.inParentHierarchy(of: parent))
        }
    }

    @MainActor
    struct EnumerateChildrenTests {
        @Test func findsDirectChildrenByName() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            
            child1.name = "player"
            child2.name = "enemy"
            child3.name = "player"
            
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            
            var foundNodes: [Node] = []
            parent.enumerateChildren(withName: "player") { node, stop in
                foundNodes.append(node)
            }
            
            try #require(foundNodes.count == 2)
            #expect(foundNodes.contains(where: { $0 === child1 }))
            #expect(foundNodes.contains(where: { $0 === child3 }))
        }
        
        @Test func supportsWildcardMatching() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            let child4 = Node()
            
            child1.name = "player1"
            child2.name = "player2"
            child3.name = "enemy"
            child4.name = "powerup"
            
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            parent.addChild(child4)
            
            var foundNodes: [Node] = []
            parent.enumerateChildren(withName: "player*") { node, stop in
                foundNodes.append(node)
            }
            
            try #require(foundNodes.count == 2)
            #expect(foundNodes.contains(where: { $0 === child1 }))
            #expect(foundNodes.contains(where: { $0 === child2 }))
        }
        
        @Test func supportsStopParameter() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            
            child1.name = "test"
            child2.name = "test"
            child3.name = "test"
            
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            
            var foundNodes: [Node] = []
            parent.enumerateChildren(withName: "test") { node, stop in
                foundNodes.append(node)
                if foundNodes.count == 2 {
                    stop = true
                }
            }
            
            #expect(foundNodes.count == 2)
        }
        
        @Test func searchesFromRootWithSlashPrefix() async throws {
            let root = Node()
            let branch1 = Node()
            let branch2 = Node()
            let leaf1 = Node()
            let leaf2 = Node()
            
            root.name = "root"
            branch1.name = "branch"
            branch2.name = "branch"
            leaf1.name = "target"
            leaf2.name = "target"
            
            root.addChild(branch1)
            root.addChild(branch2)
            branch1.addChild(leaf1)
            branch2.addChild(leaf2)
            
            var foundNodes: [Node] = []
            leaf1.enumerateChildren(withName: "/target") { node, stop in
                foundNodes.append(node)
            }
            
            // Should find nothing because /target searches from root's children
            #expect(foundNodes.isEmpty)
            
            foundNodes.removeAll()
            leaf1.enumerateChildren(withName: "/branch") { node, stop in
                foundNodes.append(node)
            }
            
            // Should find both branches as they are direct children of root
            #expect(foundNodes.count == 2)
        }
        
        @Test func searchesRecursivelyWithDoubleSlashPrefix() async throws {
            let root = Node()
            let branch1 = Node()
            let branch2 = Node()
            let leaf1 = Node()
            let leaf2 = Node()
            let deep = Node()
            
            root.name = "root"
            branch1.name = "branch"
            branch2.name = "branch"
            leaf1.name = "leaf"
            leaf2.name = "leaf"
            deep.name = "target"
            
            root.addChild(branch1)
            root.addChild(branch2)
            branch1.addChild(leaf1)
            branch2.addChild(leaf2)
            leaf1.addChild(deep)
            
            var foundNodes: [Node] = []
            leaf2.enumerateChildren(withName: "//target") { node, stop in
                foundNodes.append(node)
            }
            
            try #require(foundNodes.count == 1)
            #expect(foundNodes[0] === deep)
        }
        
        @Test func returnsRootWithSingleSlash() async throws {
            let root = Node()
            let child = Node()
            
            root.name = "root"
            child.name = "child"
            
            root.addChild(child)
            
            var foundNodes: [Node] = []
            child.enumerateChildren(withName: "/") { node, stop in
                foundNodes.append(node)
            }
            
            try #require(foundNodes.count == 1)
            #expect(foundNodes[0] === root)
        }
        
        @Test func supportsDotForCurrentNode() async throws {
            let parent = Node()
            let child = Node()
            
            parent.name = "parent"
            child.name = "child"
            
            parent.addChild(child)
            
            var foundNodes: [Node] = []
            child.enumerateChildren(withName: ".") { node, stop in
                foundNodes.append(node)
            }
            
            try #require(foundNodes.count == 1)
            #expect(foundNodes[0] === child)
        }
        
        @Test func supportsDoubleDotForParent() async throws {
            let grandparent = Node()
            let parent = Node()
            let child = Node()
            
            grandparent.name = "grandparent"
            parent.name = "parent"
            child.name = "child"
            
            grandparent.addChild(parent)
            parent.addChild(child)
            
            var foundNodes: [Node] = []
            child.enumerateChildren(withName: "..") { node, stop in
                foundNodes.append(node)
            }
            
            try #require(foundNodes.count == 1)
            #expect(foundNodes[0] === parent)
        }
        
        @Test func supportsPathTraversalWithDot() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            
            parent.name = "parent"
            child1.name = "child1"
            child2.name = "child2"
            
            parent.addChild(child1)
            parent.addChild(child2)
            
            var foundNodes: [Node] = []
            child1.enumerateChildren(withName: "../child2") { node, stop in
                foundNodes.append(node)
            }
            
            try #require(foundNodes.count == 1)
            #expect(foundNodes[0] === child2)
        }
        
        @Test func supportsPathTraversalWithDotAndSlash() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let grandchild1 = Node()
            let grandchild2 = Node()
            
            parent.name = "parent"
            child1.name = "child1"
            child2.name = "child2"
            grandchild1.name = "target"
            grandchild2.name = "target"
            
            parent.addChild(child1)
            parent.addChild(child2)
            child1.addChild(grandchild1)
            child2.addChild(grandchild2)
            
            var foundNodes: [Node] = []
            child1.enumerateChildren(withName: "./target") { node, stop in
                foundNodes.append(node)
            }
            
            try #require(foundNodes.count == 1)
            #expect(foundNodes[0] === grandchild1)
        }
        
        @Test func handlesEmptyResults() async throws {
            let parent = Node()
            let child = Node()
            
            parent.name = "parent"
            child.name = "child"
            
            parent.addChild(child)
            
            var foundNodes: [Node] = []
            parent.enumerateChildren(withName: "nonexistent") { node, stop in
                foundNodes.append(node)
            }
            
            #expect(foundNodes.isEmpty)
        }
        
        @Test func handlesComplexWildcardPatterns() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            let child4 = Node()
            let child5 = Node()
            let child6 = Node()
            
            // Test names with regex special characters that should be escaped
            child1.name = "items"
            child2.name = "item+shield"
            child3.name = "weapon?"
            child4.name = "item.potion"
            child5.name = "item^bow"
            child6.name = "item$staff"
            
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            parent.addChild(child4)
            parent.addChild(child5)
            parent.addChild(child6)
            
            // Test match with brackets
            var foundNodes: [Node] = []
            parent.enumerateChildren(withName: "item[s1]") { node, stop in
                foundNodes.append(node)
            }
            
            try #require(foundNodes.count == 1)
            #expect(foundNodes[0] === child1)
            
            // Test wildcard with special characters
            foundNodes.removeAll()
            parent.enumerateChildren(withName: "item*") { node, stop in
                foundNodes.append(node)
            }
            
            // Should find all nodes starting with "item"
            try #require(foundNodes.count == 5)
            #expect(foundNodes.contains(where: { $0 === child1 }))
            #expect(foundNodes.contains(where: { $0 === child2 }))
            #expect(foundNodes.contains(where: { $0 === child4 }))
            #expect(foundNodes.contains(where: { $0 === child5 }))
            #expect(foundNodes.contains(where: { $0 === child6 }))
        }
        
        @Test func worksWithDeepHierarchies() async throws {
            let root = Node()
            let level1 = Node()
            let level2 = Node()
            let level3 = Node()
            let target = Node()
            
            root.name = "root"
            level1.name = "level1"
            level2.name = "level2"
            level3.name = "level3"
            target.name = "target"
            
            root.addChild(level1)
            level1.addChild(level2)
            level2.addChild(level3)
            level3.addChild(target)
            
            var foundNodes: [Node] = []
            root.enumerateChildren(withName: "//target") { node, stop in
                foundNodes.append(node)
            }
            
            try #require(foundNodes.count == 1)
            #expect(foundNodes[0] === target)
        }
        
        @Test func handlesNodeWithoutParent() async throws {
            let orphan = Node()
            
            orphan.name = "orphan"
            
            var foundNodes: [Node] = []
            orphan.enumerateChildren(withName: "..") { node, stop in
                foundNodes.append(node)
            }
            
            // Should find nothing since there's no parent
            #expect(foundNodes.isEmpty)
        }
        
        @Test func documentationExample1() async throws {
            let root = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            
            child1.name = "MyName"
            child2.name = "OtherName"
            child3.name = "MyName"
            
            root.addChild(child1)
            root.addChild(child2)
            root.addChild(child3)

            var foundNodes: [Node] = []
            root.enumerateChildren(withName: "MyName") { node, stop in
                foundNodes.append(node)
            }
            
            try #require(foundNodes.count == 2)
            #expect(foundNodes.contains(where: { $0 === child1 }))
            #expect(foundNodes.contains(where: { $0 === child3 }))
        }
        
        @Test func documentationExample2() async throws {
            let root = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            let grandchild = Node()
            
            child1.name = "MyName"
            child2.name = "OtherName"
            child3.name = "MyName"
            
            root.addChild(child1)
            root.addChild(child2)
            root.addChild(child3)
            child2.addChild(grandchild)
            
            var foundNodes: [Node] = []
            grandchild.enumerateChildren(withName: "/MyName") { node, stop in
                foundNodes.append(node)
            }
            
            try #require(foundNodes.count == 2)
            #expect(foundNodes.contains(where: { $0 === child1 }))
            #expect(foundNodes.contains(where: { $0 === child3 }))
        }
        
        @Test func documentationExample3() async throws {
            let root = Node()
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            let grandchild = Node()
            
            child1.name = "MyName"
            child2.name = "OtherName"
            child3.name = "MyName"
            grandchild.name = "MyName"
            
            root.addChild(parent)
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            child2.addChild(grandchild)
            
            var foundNodes: [Node] = []
            grandchild.enumerateChildren(withName: "//MyName") { node, stop in
                foundNodes.append(node)
            }
            
            try #require(foundNodes.count == 3)
            #expect(foundNodes.contains(where: { $0 === child1 }))
            #expect(foundNodes.contains(where: { $0 === child3 }))
            #expect(foundNodes.contains(where: { $0 === grandchild }))
        }
        
        @Test func documentationExample4() async throws {
            let root = Node()
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            let grandchild = Node()
            
            root.name = "MyName"
            parent.name = "MyName"
            child1.name = "MyName"
            child2.name = "OtherName"
            child3.name = "MyName"
            grandchild.name = "MyName"
            
            root.addChild(parent)
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            child2.addChild(grandchild)
            
            var foundNodes: [Node] = []
            parent.enumerateChildren(withName: ".//MyName") { node, stop in
                foundNodes.append(node)
            }
            
            try #require(foundNodes.count == 3)
            #expect(foundNodes.contains(where: { $0 === child1 }))
            #expect(foundNodes.contains(where: { $0 === child3 }))
            #expect(foundNodes.contains(where: { $0 === grandchild }))
        }

        @Test func documentationExample5() async throws {
            let root = Node()
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            let grandchild = Node()

            child1.name = "MyName"
            child2.name = "OtherName"
            child3.name = "MyName"
            grandchild.name = "MyName"

            root.addChild(parent)
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            child2.addChild(grandchild)

            var foundNodes: [Node] = []
            parent.enumerateChildren(withName: "//MyName/..") { node, stop in
                foundNodes.append(node)
            }

            try #require(foundNodes.count == 3)
            #expect(foundNodes.count(where: { $0 === parent }) == 2)
            #expect(foundNodes.contains(where: { $0 === child2 }))
        }

        @Test func documentationExample6() async throws {
            let root = Node()
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            let grandchild = Node()

            root.addChild(parent)
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            child2.addChild(grandchild)

            var foundNodes: [Node] = []
            parent.enumerateChildren(withName: "//*") { node, stop in
                foundNodes.append(node)
            }

            try #require(foundNodes.count == 6)
            #expect(foundNodes.contains(where: { $0 === root }))
            #expect(foundNodes.contains(where: { $0 === parent }))
            #expect(foundNodes.contains(where: { $0 === child1 }))
            #expect(foundNodes.contains(where: { $0 === child2 }))
            #expect(foundNodes.contains(where: { $0 === child3 }))
            #expect(foundNodes.contains(where: { $0 === grandchild }))
        }

        @Test func documentationExample7() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            let child4 = Node()

            child1.name = "A0"
            child2.name = "A1"
            child3.name = "A9"
            child4.name = "B1"

            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            parent.addChild(child4)

            var foundNodes: [Node] = []
            parent.enumerateChildren(withName: "A[0-9]") { node, stop in
                foundNodes.append(node)
            }

            try #require(foundNodes.count == 3)
            #expect(foundNodes.contains(where: { $0 === child1 }))
            #expect(foundNodes.contains(where: { $0 === child2 }))
            #expect(foundNodes.contains(where: { $0 === child3 }))
        }

        @Test func documentationExample8() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            let grandchild1 = Node()
            let grandchild2 = Node()
            let grandchild3 = Node()

            child1.name = "Abby"
            child2.name = "Abbot"
            child3.name = "Abby"
            grandchild1.name = "Norm"
            grandchild2.name = "Normal"
            grandchild3.name = "Normal"

            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            child1.addChild(grandchild1)
            child2.addChild(grandchild2)
            child3.addChild(grandchild3)

            var foundNodes: [Node] = []
            parent.enumerateChildren(withName: "Abby/Normal") { node, stop in
                foundNodes.append(node)
            }

            try #require(foundNodes.count == 1)
            #expect(foundNodes.contains(where: { $0 === grandchild3 }))
        }

        @Test func documentationExample9() async throws {
            let root = Node()
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()
            let grandchild1 = Node()
            let grandchild2 = Node()
            let grandchild3 = Node()

            child1.name = "Abby"
            child2.name = "Abbot"
            child3.name = "Abby"
            grandchild1.name = "Norm"
            grandchild2.name = "Normal"
            grandchild3.name = "Normal"

            root.addChild(parent)
            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)
            child1.addChild(grandchild1)
            child2.addChild(grandchild2)
            child3.addChild(grandchild3)

            var foundNodes: [Node] = []
            child2.enumerateChildren(withName: "//Abby/Normal") { node, stop in
                foundNodes.append(node)
            }

            try #require(foundNodes.count == 1)
            #expect(foundNodes.contains(where: { $0 === grandchild3 }))
        }
    }

//    @MainActor
//    struct SceneTests {
//        @Test func returnsNilWhenNodeHasNoParent() async throws {
//            let node = Node()
//            
//            #expect(node.scene == nil)
//        }
//        
//        @Test func returnsSelfWhenNodeIsScene() async throws {
//            let scene = Scene()
//            
//            #expect(scene.scene === scene)
//        }
//        
//        @Test func returnsParentSceneWhenDirectChild() async throws {
//            let scene = Scene()
//            let child = Node()
//            
//            scene.addChild(child)
//            
//            #expect(child.scene === scene)
//        }
//        
//        @Test func returnsRootSceneInDeepHierarchy() async throws {
//            let scene = Scene()
//            let level1 = Node()
//            let level2 = Node()
//            let level3 = Node()
//            
//            scene.addChild(level1)
//            level1.addChild(level2)
//            level2.addChild(level3)
//            
//            #expect(level1.scene === scene)
//            #expect(level2.scene === scene)
//            #expect(level3.scene === scene)
//        }
//        
//        @Test func returnsNilWhenNotInSceneHierarchy() async throws {
//            let parent = Node()
//            let child = Node()
//            
//            parent.addChild(child)
//            
//            #expect(parent.scene == nil)
//            #expect(child.scene == nil)
//        }
//        
//        @Test func updatesWhenNodeMovesToScene() async throws {
//            let scene = Scene()
//            let regularParent = Node()
//            let child = Node()
//            
//            regularParent.addChild(child)
//            #expect(child.scene == nil)
//
//            child.removeFromParent()
//            scene.addChild(child)
//            #expect(child.scene === scene)
//        }
//        
//        @Test func updatesWhenNodeMovesFromScene() async throws {
//            let scene = Scene()
//            let regularParent = Node()
//            let child = Node()
//            
//            scene.addChild(child)
//            #expect(child.scene === scene)
//
//            child.removeFromParent()
//            regularParent.addChild(child)
//            #expect(child.scene == nil)
//        }
//        
//        @Test func updatesWhenSubtreeMovesToScene() async throws {
//            let scene = Scene()
//            let parent = Node()
//            let child = Node()
//            let grandchild = Node()
//            
//            parent.addChild(child)
//            child.addChild(grandchild)
//            
//            #expect(parent.scene == nil)
//            #expect(child.scene == nil)
//            #expect(grandchild.scene == nil)
//            
//            scene.addChild(parent)
//            
//            #expect(parent.scene === scene)
//            #expect(child.scene === scene)
//            #expect(grandchild.scene === scene)
//        }
//    }

    @MainActor
    struct RunActionTests {
        @Test func runsActionWithGeneratedKey() async throws {
            let node = Node()
            var executed = false
            let action = Action.run { executed = true }

            node.run(action)

            #expect(node.hasActions())
            #expect(!executed) // Not executed until update is called
        }

        @Test func runsActionWithSpecificKey() async throws {
            let node = Node()
            let action = Action.run {}
            let key = "testAction"

            node.run(action, withKey: key)

            #expect(node.hasActions())
            #expect(node.action(forKey: key) === action)
        }

        @Test func allowsMultipleActionsWithDifferentKeys() async throws {
            let node = Node()
            let action1 = Action.run {}
            let action2 = Action.run {}

            node.run(action1, withKey: "action1")
            node.run(action2, withKey: "action2")

            #expect(node.action(forKey: "action1") === action1)
            #expect(node.action(forKey: "action2") === action2)
        }

        @Test func replacesActionWithSameKey() async throws {
            let node = Node()
            let action1 = Action.run {}
            let action2 = Action.run {}
            let key = "sameKey"

            node.run(action1, withKey: key)
            node.run(action2, withKey: key)

            #expect(node.action(forKey: key) === action2)
            #expect(node.action(forKey: key) !== action1)
        }

        @Test func startsActionOnRun() async throws {
            let node = Node()
            var startCalled = false

            let testAction = TestAction(onStart: { startCalled = true })
            let action = Action(testAction, duration: 1.0)

            node.run(action)

            #expect(startCalled)
        }

        @Test func runWithCompletion() async throws {
            let node = Node()
            var actionUpdated = false
            var completionExecuted = false

            let timedAction = Action(TestAction(onUpdate: { _ in actionUpdated = true }), duration: 0.1)

            node.run(timedAction) {
                completionExecuted = true
            }

            // First update - should update timed action but not complete
            node.update(deltaTime: 0.05)
            #expect(actionUpdated)
            #expect(!completionExecuted)
            #expect(node.hasActions())

            // Second update - should complete timed action and execute completion
            node.update(deltaTime: 0.05)
            #expect(completionExecuted)
            #expect(!node.hasActions())
        }
    }

    @MainActor
    struct RemoveAllActionsTests {
        @Test func removeAllActionsFromEmptyNode() async throws {
            let node = Node()
            
            node.removeAllActions()
            
            #expect(!node.hasActions())
        }
        
        @Test func removeAllActionsFromNodeWithSingleAction() async throws {
            let node = Node()
            let action = Action.run { }
            
            node.run(action, withKey: "test")
            #expect(node.hasActions())
            
            node.removeAllActions()
            
            #expect(!node.hasActions())
            #expect(node.action(forKey: "test") == nil)
        }
        
        @Test func removeAllActionsFromNodeWithMultipleActions() async throws {
            let node = Node()
            let action1 = Action.run { }
            let action2 = Action.run { }
            let action3 = Action.run { }
            
            node.run(action1, withKey: "action1")
            node.run(action2, withKey: "action2")
            node.run(action3, withKey: "action3")
            
            #expect(node.hasActions())
            #expect(node.action(forKey: "action1") === action1)
            #expect(node.action(forKey: "action2") === action2)
            #expect(node.action(forKey: "action3") === action3)
            
            node.removeAllActions()
            
            #expect(!node.hasActions())
            #expect(node.action(forKey: "action1") == nil)
            #expect(node.action(forKey: "action2") == nil)
            #expect(node.action(forKey: "action3") == nil)
        }
        
        @Test func removeAllActionsAllowsAddingNewActions() async throws {
            let node = Node()
            let oldAction = Action.run { }
            let newAction = Action.run { }
            
            node.run(oldAction, withKey: "old")
            node.removeAllActions()
            node.run(newAction, withKey: "new")
            
            #expect(node.hasActions())
            #expect(node.action(forKey: "old") == nil)
            #expect(node.action(forKey: "new") === newAction)
        }
    }

    @MainActor
    struct RemoveActionWithKeyTests {
        @Test func removeActionWithKeyFromEmptyNode() async throws {
            let node = Node()
            
            node.removeAction(forKey: "nonexistent")
            
            #expect(!node.hasActions())
        }
        
        @Test func removeActionWithNonexistentKey() async throws {
            let node = Node()
            let action = Action.run { }
            
            node.run(action, withKey: "existing")
            node.removeAction(forKey: "nonexistent")
            
            #expect(node.hasActions())
            #expect(node.action(forKey: "existing") === action)
        }
        
        @Test func removeActionWithSpecificKey() async throws {
            let node = Node()
            let action = Action.run { }
            let key = "testAction"
            
            node.run(action, withKey: key)
            #expect(node.action(forKey: key) === action)
            
            node.removeAction(forKey: key)
            
            #expect(node.action(forKey: key) == nil)
        }
        
        @Test func removeOneActionFromMultiple() async throws {
            let node = Node()
            let action1 = Action.run { }
            let action2 = Action.run { }
            let action3 = Action.run { }
            
            node.run(action1, withKey: "action1")
            node.run(action2, withKey: "action2")
            node.run(action3, withKey: "action3")
            
            node.removeAction(forKey: "action2")
            
            #expect(node.hasActions())
            #expect(node.action(forKey: "action1") === action1)
            #expect(node.action(forKey: "action2") == nil)
            #expect(node.action(forKey: "action3") === action3)
        }
        
        @Test func removeLastActionMakesNodeHaveNoActions() async throws {
            let node = Node()
            let action = Action.run { }
            
            node.run(action, withKey: "only")
            #expect(node.hasActions())
            
            node.removeAction(forKey: "only")
            
            #expect(!node.hasActions())
        }
        
        @Test func removeActionAllowsReaddingWithSameKey() async throws {
            let node = Node()
            let action1 = Action.run { }
            let action2 = Action.run { }
            let key = "reusedKey"
            
            node.run(action1, withKey: key)
            node.removeAction(forKey: key)
            node.run(action2, withKey: key)
            
            #expect(node.action(forKey: key) === action2)
            #expect(node.action(forKey: key) !== action1)
        }
    }

    @MainActor
    struct UpdateDeltaTimeTests {
        @Test func updateWithNoPausedNodeAndNoActions() async throws {
            let node = Node()
            
            node.update(deltaTime: 0.1)
            
            #expect(!node.hasActions())
        }
        
        @Test func updateSkipsWhenNodeIsPaused() async throws {
            let node = Node()
            var executed = false
            let action = Action.run { executed = true }
            
            node.run(action, withKey: "test")
            node.isPaused = true
            
            node.update(deltaTime: 0.1)
            
            #expect(!executed)
            #expect(node.hasActions()) // Action should still be there
        }
        
        @Test func updateExecutesRunActionImmediately() async throws {
            let node = Node()
            var executed = false
            let action = Action.run { executed = true }
            
            node.run(action, withKey: "test")
            node.update(deltaTime: 0.1)
            
            #expect(executed)
            #expect(!node.hasActions()) // Action should be removed after execution
        }
        
        @Test func updateAppliesSpeedModifier() async throws {
            let node = Node()
            var totalDeltaTime: TimeInterval = 0

            let testAction = TestAction(onUpdate: { deltaTime in
                totalDeltaTime += deltaTime
            })
            let action = Action(testAction, duration: 1.0)
            
            node.speed = 2.0
            node.run(action, withKey: "test")
            node.update(deltaTime: 0.1)
            
            #expect(totalDeltaTime == 0.2) // 0.1 * 2.0 speed modifier
        }
        
        @Test func updateRemovesActionsAfterDuration() async throws {
            let node = Node()
            var updateCount = 0
            
            let testAction = TestAction(onUpdate: { _ in updateCount += 1 })
            let action = Action(testAction, duration: 0.2)
            
            node.run(action, withKey: "test")
            
            // First update - action should still be running
            node.update(deltaTime: 0.1)
            #expect(updateCount == 1)
            #expect(node.hasActions())
            
            // Second update - action should be removed after total duration
            node.update(deltaTime: 0.1)
            #expect(updateCount == 2)
            #expect(!node.hasActions())
        }
        
        @Test func updateHandlesMultipleActions() async throws {
            let node = Node()
            var executed1 = false
            var executed2 = false
            var executed3 = false
            
            let action1 = Action.run { executed1 = true }
            let action2 = Action.run { executed2 = true }
            let action3 = Action.run { executed3 = true }
            
            node.run(action1, withKey: "action1")
            node.run(action2, withKey: "action2")
            node.run(action3, withKey: "action3")
            
            node.update(deltaTime: 0.1)
            
            #expect(executed1)
            #expect(executed2)
            #expect(executed3)
            #expect(!node.hasActions())
        }
        
        @Test func updateTracksElapsedTimeCorrectly() async throws {
            let node = Node()
            var updateCallCount = 0
            
            let testAction = TestAction(onUpdate: { _ in updateCallCount += 1 })
            let action = Action(testAction, duration: 0.3)
            
            node.run(action, withKey: "test")
            
            // Update 3 times with 0.1 each (total 0.3, equals duration)
            node.update(deltaTime: 0.1)
            #expect(updateCallCount == 1)
            #expect(node.hasActions())
            
            node.update(deltaTime: 0.1)
            #expect(updateCallCount == 2)
            #expect(node.hasActions())
            
            node.update(deltaTime: 0.1)
            #expect(updateCallCount == 3)
            #expect(!node.hasActions()) // Should be removed after reaching duration
        }
        
        @Test func updateWithZeroDuration() async throws {
            let node = Node()
            var executed = false

            let testAction = TestAction(onUpdate: { _ in executed = true })
            let action = Action(testAction, duration: 0.0)

            node.run(action, withKey: "test")
            node.update(deltaTime: 0.1)

            #expect(executed)
            #expect(!node.hasActions()) // Should be removed immediately
        }

        @Test func updateUpdatesChildActions() async throws {
            let parent = Node()
            let child = Node()
            parent.addChild(child)

            var childActionExecuted = false
            let action = Action.run { childActionExecuted = true }
            child.run(action, withKey: "test")

            parent.update(deltaTime: 0.1)

            #expect(childActionExecuted)
            #expect(!child.hasActions())
        }

        @Test func updateUpdatesNestedChildActions() async throws {
            let grandparent = Node()
            let parent = Node()
            let child = Node()
            grandparent.addChild(parent)
            parent.addChild(child)

            var childActionExecuted = false
            let action = Action.run { childActionExecuted = true }
            child.run(action, withKey: "test")

            grandparent.update(deltaTime: 0.1)

            #expect(childActionExecuted)
            #expect(!child.hasActions())
        }

        @Test func updateRespectsChildPausedState() async throws {
            let parent = Node()
            let child = Node()
            parent.addChild(child)

            var childActionExecuted = false
            let action = Action.run { childActionExecuted = true }
            child.run(action, withKey: "test")
            child.isPaused = true

            parent.update(deltaTime: 0.1)

            #expect(!childActionExecuted)
            #expect(child.hasActions())
        }
    }

    @MainActor
    struct WorldTransformTests {
        @Test func returnsIdentityForNodeAtOrigin() async throws {
            let node = Node()

            let transform = node.worldTransform

            // Should be identity matrix for node at origin with no rotation/scale
            // Matrix structure: [cos*sx, sin, 0], [-sin, cos*sy, 0], [tx, ty, 1]
            #expect(transform.m00.isApproximatelyEqual(to: 1.0)) // cos(0) * scale.x = 1 * 1 = 1
            #expect(transform.m01.isApproximatelyEqual(to: 0.0)) // sin(0) = 0
            #expect(transform.m02.isApproximatelyEqual(to: 0.0)) // homogeneous
            #expect(transform.m10.isApproximatelyEqual(to: 0.0)) // -sin(0) = 0
            #expect(transform.m11.isApproximatelyEqual(to: 1.0)) // cos(0) * scale.y = 1 * 1 = 1
            #expect(transform.m12.isApproximatelyEqual(to: 0.0)) // homogeneous
            #expect(transform.m20.isApproximatelyEqual(to: 0.0)) // position.x = 0
            #expect(transform.m21.isApproximatelyEqual(to: 0.0)) // position.y = 0
            #expect(transform.m22.isApproximatelyEqual(to: 1.0)) // homogeneous
        }

        @Test func correctlyTransformsPosition() async throws {
            let node = Node()
            node.position = Point(x: 10, y: 20)

            let transform = node.worldTransform

            // Check entire matrix for position-only transform
            #expect(transform.m00.isApproximatelyEqual(to: 1.0)) // cos(0) * scale.x = 1
            #expect(transform.m01.isApproximatelyEqual(to: 0.0)) // sin(0) = 0
            #expect(transform.m02.isApproximatelyEqual(to: 0.0)) // homogeneous
            #expect(transform.m10.isApproximatelyEqual(to: 0.0)) // -sin(0) = 0
            #expect(transform.m11.isApproximatelyEqual(to: 1.0)) // cos(0) * scale.y = 1
            #expect(transform.m12.isApproximatelyEqual(to: 0.0)) // homogeneous
            #expect(transform.m20.isApproximatelyEqual(to: 10.0)) // position.x
            #expect(transform.m21.isApproximatelyEqual(to: 20.0)) // position.y
            #expect(transform.m22.isApproximatelyEqual(to: 1.0)) // homogeneous
        }

        @Test func correctlyTransformsScale() async throws {
            let node = Node()
            node.scale = Scale(x: 2.0, y: 3.0)

            let transform = node.worldTransform

            // Check entire matrix for scale-only transform
            #expect(transform.m00.isApproximatelyEqual(to: 2.0)) // cos(0) * scale.x = 1 * 2 = 2
            #expect(transform.m01.isApproximatelyEqual(to: 0.0)) // sin(0) = 0
            #expect(transform.m02.isApproximatelyEqual(to: 0.0)) // homogeneous
            #expect(transform.m10.isApproximatelyEqual(to: 0.0)) // -sin(0) = 0
            #expect(transform.m11.isApproximatelyEqual(to: 3.0)) // cos(0) * scale.y = 1 * 3 = 3
            #expect(transform.m12.isApproximatelyEqual(to: 0.0)) // homogeneous
            #expect(transform.m20.isApproximatelyEqual(to: 0.0)) // position.x = 0
            #expect(transform.m21.isApproximatelyEqual(to: 0.0)) // position.y = 0
            #expect(transform.m22.isApproximatelyEqual(to: 1.0)) // homogeneous
        }

        @Test func correctlyTransformsRotation() async throws {
            let node = Node()
            node.zRotation = .pi / 3 // 60 degrees

            let transform = node.worldTransform

            // Check entire matrix for 60-degree rotation
            let cosVal = cos(-Double.pi / 3)
            let sinVal = sin(-Double.pi / 3)

            #expect(transform.m00.isApproximatelyEqual(to: cosVal)) // cos(π/3) * scale.x
            #expect(transform.m01.isApproximatelyEqual(to: sinVal)) // sin(π/3) * scale.x
            #expect(transform.m02.isApproximatelyEqual(to: 0.0)) // homogeneous
            #expect(transform.m10.isApproximatelyEqual(to: -sinVal)) // -sin(π/3) * scale.y
            #expect(transform.m11.isApproximatelyEqual(to: cosVal)) // cos(π/3) * scale.y
            #expect(transform.m12.isApproximatelyEqual(to: 0.0)) // homogeneous
            #expect(transform.m20.isApproximatelyEqual(to: 0.0)) // position.x = 0
            #expect(transform.m21.isApproximatelyEqual(to: 0.0)) // position.y = 0
            #expect(transform.m22.isApproximatelyEqual(to: 1.0)) // homogeneous
        }

        @Test func correctlyTransformsScaleRotationAndPosition() async throws {
            let node = Node()
            node.scale = Scale(x: 2.0, y: 3.0)
            node.zRotation = .pi / 3 // 60 degrees
            node.position = Point(x: 10, y: 20)

            let transform = node.worldTransform

            // Check entire matrix for 60-degree rotation with scale and position
            let cosVal = cos(-Double.pi / 3)
            let sinVal = sin(-Double.pi / 3)

            #expect(transform.m00.isApproximatelyEqual(to: cosVal * 2.0)) // cos(π/4) * 2.0
            #expect(transform.m01.isApproximatelyEqual(to: sinVal * 2.0)) // sin(π/4) * 2.0
            #expect(transform.m02.isApproximatelyEqual(to: 0.0)) // homogeneous
            #expect(transform.m10.isApproximatelyEqual(to: -sinVal * 3.0)) // -sin(π/4) * 3.0
            #expect(transform.m11.isApproximatelyEqual(to: cosVal * 3.0)) // cos(π/4) * 3.0
            #expect(transform.m12.isApproximatelyEqual(to: 0.0)) // homogeneous
            #expect(transform.m20.isApproximatelyEqual(to: 10.0)) // position.x
            #expect(transform.m21.isApproximatelyEqual(to: 20.0)) // position.y
            #expect(transform.m22.isApproximatelyEqual(to: 1.0)) // homogeneous
        }

        @Test func correctlyTransformsWithParent() async throws {
            let parent = Node()
            let child = Node()

            // Parent: position (100, 200), scale (2, 3), rotation 90°
            parent.position = Point(x: 100, y: 200)
            parent.scale = Scale(x: 2.0, y: 3.0)
            parent.zRotation = .pi / 2 // 90 degrees

            // Child: position (10, 20), scale (0.5, 2), rotation 45°
            child.position = Point(x: 10, y: 20)
            child.scale = Scale(x: 0.5, y: 2.0)
            child.zRotation = .pi / 4 // 45 degrees

            parent.addChild(child)

            let childTransform = child.worldTransform
            let parentTransform = parent.worldTransform

            // Verify parent transform first (90° rotation with scale)
            #expect(parentTransform.m00.isApproximatelyEqual(to: 0.0, absoluteTolerance: .ulpOfOne * 2)) // cos(-90°) * 2.0 ≈ 0
            #expect(parentTransform.m01.isApproximatelyEqual(to: -2.0)) // sin(-90°) * 2.0 ≈ -2
            #expect(parentTransform.m10.isApproximatelyEqual(to: 3.0)) // -sin(-90°) * 3.0 ≈ 3
            #expect(parentTransform.m11.isApproximatelyEqual(to: 0.0, absoluteTolerance: .ulpOfOne * 2)) // cos(-90°) * 3.0 ≈ 0
            #expect(parentTransform.m20.isApproximatelyEqual(to: 100.0)) // parent position.x
            #expect(parentTransform.m21.isApproximatelyEqual(to: 200.0)) // parent position.y

            // Child transform should be parent * child matrix multiplication
            // This is complex to calculate manually, but we can verify the transformation
            // by checking that the child's transform is different from both parent and child alone

            // Create child-only transform for comparison
            let childOnly = Node()
            childOnly.position = Point(x: 10, y: 20)
            childOnly.scale = Scale(x: 0.5, y: 2.0)
            childOnly.zRotation = .pi / 4
            let childOnlyTransform = childOnly.worldTransform

            // Child world transform should be different from child-only transform
            #expect(!childTransform.m20.isApproximatelyEqual(to: childOnlyTransform.m20))
            #expect(!childTransform.m21.isApproximatelyEqual(to: childOnlyTransform.m21))

            // Child world transform should be different from parent transform
            #expect(!childTransform.m20.isApproximatelyEqual(to: parentTransform.m20))
            #expect(!childTransform.m21.isApproximatelyEqual(to: parentTransform.m21))
        }

        @Test func correctlyTransformsDeepHierarchy() async throws {
            let grandparent = Node()
            let parent = Node()
            let child = Node()

            grandparent.position = Point(x: 100, y: 100)
            parent.position = Point(x: 10, y: 20)
            child.position = Point(x: 1, y: 2)

            grandparent.addChild(parent)
            parent.addChild(child)

            let childTransform = child.worldTransform

            // Child's world position should accumulate all ancestor positions
            #expect(childTransform.m20.isApproximatelyEqual(to: 111.0)) // 100 + 10 + 1
            #expect(childTransform.m21.isApproximatelyEqual(to: 122.0)) // 100 + 20 + 2
        }

        @Test func updatesWhenPositionChanges() async throws {
            let node = Node()
            node.position = Point(x: 5, y: 5)

            let _ = node.worldTransform // Cache initial transform

            node.position = Point(x: 10, y: 20)
            let updatedTransform = node.worldTransform

            // Should reflect new position
            #expect(updatedTransform.m20.isApproximatelyEqual(to: 10.0))
            #expect(updatedTransform.m21.isApproximatelyEqual(to: 20.0))
        }

        @Test func updatesWhenScaleChanges() async throws {
            let node = Node()
            node.scale = Scale(x: 1.0, y: 1.0)

            let _ = node.worldTransform // Cache initial transform

            node.scale = Scale(x: 2.0, y: 3.0)
            let updatedTransform = node.worldTransform

            // Should reflect new scale
            #expect(updatedTransform.m00.isApproximatelyEqual(to: 2.0))
            #expect(updatedTransform.m11.isApproximatelyEqual(to: 3.0))
        }

        @Test func updatesWhenRotationChanges() async throws {
            let node = Node()
            node.zRotation = 0

            let _ = node.worldTransform // Cache initial transform

            node.zRotation = .pi / 3
            let updatedTransform = node.worldTransform

            // Should reflect new rotation
            let cosVal = cos(-Double.pi / 3)
            let sinVal = sin(-Double.pi / 3)
            #expect(updatedTransform.m00.isApproximatelyEqual(to: cosVal)) // cos(-π/3)
            #expect(updatedTransform.m01.isApproximatelyEqual(to: sinVal)) // sin(-π/3)
            #expect(updatedTransform.m10.isApproximatelyEqual(to: -sinVal)) // -sin(-π/3)
            #expect(updatedTransform.m11.isApproximatelyEqual(to: cosVal)) // sin(-π/3)
        }

        @Test func updatesChildrenWhenParentChanges() async throws {
            let parent = Node()
            let child = Node()

            parent.position = Point(x: 10, y: 10)
            child.position = Point(x: 5, y: 5)
            parent.addChild(child)

            let _ = child.worldTransform // Cache initial transform

            parent.position = Point(x: 20, y: 30)
            let childTransform = child.worldTransform

            // Child should reflect new parent position
            #expect(childTransform.m20.isApproximatelyEqual(to: 25.0)) // 20 + 5
            #expect(childTransform.m21.isApproximatelyEqual(to: 35.0)) // 30 + 5
        }

        @Test func correctlyHandlesRemovalFromParent() async throws {
            let parent = Node()
            let child = Node()

            parent.position = Point(x: 100, y: 200)
            child.position = Point(x: 10, y: 20)
            parent.addChild(child)

            child.removeFromParent()
            let transformAfterRemoval = child.worldTransform

            // Should now use only child's local position
            #expect(transformAfterRemoval.m20.isApproximatelyEqual(to: 10.0))
            #expect(transformAfterRemoval.m21.isApproximatelyEqual(to: 20.0))
        }
    }

    @MainActor
    struct WorldZPositionTests {
        @Test func returnsZeroForNodeAtOrigin() async throws {
            let node = Node()
            
            #expect(node.worldZPosition.isApproximatelyEqual(to: 0.0))
        }
        
        @Test func returnsLocalZPosition() async throws {
            let node = Node()
            node.zPosition = 10.0
            
            #expect(node.worldZPosition.isApproximatelyEqual(to: 10.0))
        }
        
        @Test func correctlyTransformsWithParent() async throws {
            let parent = Node()
            let child = Node()
            
            parent.zPosition = 100.0
            child.zPosition = 20.0
            
            parent.addChild(child)
            
            #expect(child.worldZPosition.isApproximatelyEqual(to: 120.0)) // 100 + 20
        }
        
        @Test func correctlyTransformsDeepHierarchy() async throws {
            let grandparent = Node()
            let parent = Node()
            let child = Node()
            
            grandparent.zPosition = 100.0
            parent.zPosition = 10.0
            child.zPosition = 1.0
            
            grandparent.addChild(parent)
            parent.addChild(child)
            
            #expect(child.worldZPosition.isApproximatelyEqual(to: 111.0)) // 100 + 10 + 1
        }
        
        @Test func updatesWhenZPositionChanges() async throws {
            let node = Node()
            node.zPosition = 5.0
            
            let _ = node.worldZPosition // Cache initial value
            
            node.zPosition = 20.0
            
            #expect(node.worldZPosition.isApproximatelyEqual(to: 20.0))
        }
        
        @Test func updatesChildrenWhenParentChanges() async throws {
            let parent = Node()
            let child = Node()
            
            parent.zPosition = 10.0
            child.zPosition = 5.0
            parent.addChild(child)
            
            let _ = child.worldZPosition // Cache initial value
            
            parent.zPosition = 30.0
            
            #expect(child.worldZPosition.isApproximatelyEqual(to: 35.0)) // 30 + 5
        }
        
        @Test func correctlyHandlesRemovalFromParent() async throws {
            let parent = Node()
            let child = Node()
            
            parent.zPosition = 100.0
            child.zPosition = 20.0
            parent.addChild(child)
            
            child.removeFromParent()
            
            #expect(child.worldZPosition.isApproximatelyEqual(to: 20.0)) // Only child's local zPosition
        }
    }

    @MainActor
    struct InheritedAlphaTests {
        @Test
        func returnsSelfAlphaWhenNodeHasNoParent() async throws {
            let node = Node()
            node.alpha = 0.7
            
            #expect(node.inheritedAlpha.isApproximatelyEqual(to: 0.7))
        }
        
        @Test
        func returnsOneForDefaultAlpha() async throws {
            let node = Node()
            
            #expect(node.inheritedAlpha.isApproximatelyEqual(to: 1.0))
        }
        
        @Test
        func multipliesParentAndChildAlpha() async throws {
            let parent = Node()
            let child = Node()
            
            parent.alpha = 0.8
            child.alpha = 0.5
            
            parent.addChild(child)
            
            #expect(child.inheritedAlpha.isApproximatelyEqual(to: 0.4)) // 0.8 * 0.5
            #expect(parent.inheritedAlpha.isApproximatelyEqual(to: 0.8))
        }
        
        @Test
        func calculatesCorrectlyInDeepHierarchy() async throws {
            let root = Node()
            let level1 = Node()
            let level2 = Node()
            let level3 = Node()
            
            root.alpha = 0.8
            level1.alpha = 0.5
            level2.alpha = 0.6
            level3.alpha = 0.4
            
            root.addChild(level1)
            level1.addChild(level2)
            level2.addChild(level3)
            
            #expect(root.inheritedAlpha.isApproximatelyEqual(to: 0.8))
            #expect(level1.inheritedAlpha.isApproximatelyEqual(to: 0.4)) // 0.8 * 0.5
            #expect(level2.inheritedAlpha.isApproximatelyEqual(to: 0.24)) // 0.8 * 0.5 * 0.6
            #expect(level3.inheritedAlpha.isApproximatelyEqual(to: 0.096)) // 0.8 * 0.5 * 0.6 * 0.4
        }
        
        @Test
        func updatesWhenParentAlphaChanges() async throws {
            let parent = Node()
            let child = Node()
            
            parent.alpha = 0.8
            child.alpha = 0.5
            
            parent.addChild(child)
            
            #expect(child.inheritedAlpha.isApproximatelyEqual(to: 0.4))
            
            parent.alpha = 0.6
            
            #expect(child.inheritedAlpha.isApproximatelyEqual(to: 0.3)) // 0.6 * 0.5
        }
        
        @Test
        func updatesWhenOwnAlphaChanges() async throws {
            let parent = Node()
            let child = Node()
            
            parent.alpha = 0.8
            child.alpha = 0.5
            
            parent.addChild(child)
            
            #expect(child.inheritedAlpha.isApproximatelyEqual(to: 0.4))
            
            child.alpha = 0.25
            
            #expect(child.inheritedAlpha.isApproximatelyEqual(to: 0.2)) // 0.8 * 0.25
        }
        
        @Test
        func updatesWhenNodeMovesToNewParent() async throws {
            let parent1 = Node()
            let parent2 = Node()
            let child = Node()
            
            parent1.alpha = 0.8
            parent2.alpha = 0.6
            child.alpha = 0.5
            
            parent1.addChild(child)
            #expect(child.inheritedAlpha.isApproximatelyEqual(to: 0.4)) // 0.8 * 0.5
            
            child.move(toParent: parent2)
            #expect(child.inheritedAlpha.isApproximatelyEqual(to: 0.3)) // 0.6 * 0.5
        }
        
        @Test
        func updatesWhenNodeRemovedFromParent() async throws {
            let parent = Node()
            let child = Node()
            
            parent.alpha = 0.8
            child.alpha = 0.5
            
            parent.addChild(child)
            #expect(child.inheritedAlpha.isApproximatelyEqual(to: 0.4))
            
            child.removeFromParent()
            #expect(child.inheritedAlpha.isApproximatelyEqual(to: 0.5)) // Only its own alpha
        }
        
        @Test
        func updatesWhenSubtreeMovesToNewParent() async throws {
            let root1 = Node()
            let root2 = Node()
            let level1 = Node()
            let level2 = Node()
            
            root1.alpha = 0.8
            root2.alpha = 0.4
            level1.alpha = 0.5
            level2.alpha = 0.6
            
            root1.addChild(level1)
            level1.addChild(level2)
            
            #expect(level2.inheritedAlpha.isApproximatelyEqual(to: 0.24)) // 0.8 * 0.5 * 0.6
            
            // Move level1 (with level2 as child) to root2
            level1.move(toParent: root2)
            
            #expect(level2.inheritedAlpha.isApproximatelyEqual(to: 0.12)) // 0.4 * 0.5 * 0.6
        }
    }

    @MainActor
    struct InheritedHiddenTests {
        @Test
        func returnsSelfHiddenWhenNodeHasNoParent() async throws {
            let node = Node()
            node.isHidden = true
            
            #expect(node.hasInheritedHidden == true)
        }
        
        @Test
        func returnsFalseForDefaultHidden() async throws {
            let node = Node()
            
            #expect(node.hasInheritedHidden == false)
        }
        
        @Test
        func returnsParentHiddenWhenChildVisible() async throws {
            let parent = Node()
            let child = Node()
            
            parent.isHidden = true
            child.isHidden = false
            
            parent.addChild(child)
            
            #expect(child.hasInheritedHidden == true)
            #expect(parent.hasInheritedHidden == true)
        }
        
        @Test
        func returnsTrueWhenChildHiddenButParentVisible() async throws {
            let parent = Node()
            let child = Node()
            
            parent.isHidden = false
            child.isHidden = true
            
            parent.addChild(child)
            
            #expect(child.hasInheritedHidden == true)
            #expect(parent.hasInheritedHidden == false)
        }
        
        @Test
        func returnsTrueWhenBothParentAndChildHidden() async throws {
            let parent = Node()
            let child = Node()
            
            parent.isHidden = true
            child.isHidden = true
            
            parent.addChild(child)
            
            #expect(child.hasInheritedHidden == true)
            #expect(parent.hasInheritedHidden == true)
        }
        
        @Test
        func calculatesCorrectlyInDeepHierarchy() async throws {
            let root = Node()
            let level1 = Node()
            let level2 = Node()
            let level3 = Node()
            
            root.isHidden = false
            level1.isHidden = false
            level2.isHidden = true
            level3.isHidden = false
            
            root.addChild(level1)
            level1.addChild(level2)
            level2.addChild(level3)
            
            #expect(root.hasInheritedHidden == false)
            #expect(level1.hasInheritedHidden == false)
            #expect(level2.hasInheritedHidden == true)
            #expect(level3.hasInheritedHidden == true) // Inherits from level2 being hidden
        }
        
        @Test
        func updatesWhenParentHiddenChanges() async throws {
            let parent = Node()
            let child = Node()
            
            parent.isHidden = false
            child.isHidden = false
            
            parent.addChild(child)
            
            #expect(child.hasInheritedHidden == false)
            
            parent.isHidden = true
            
            #expect(child.hasInheritedHidden == true)
        }
        
        @Test
        func updatesWhenOwnHiddenChanges() async throws {
            let parent = Node()
            let child = Node()
            
            parent.isHidden = false
            child.isHidden = false
            
            parent.addChild(child)
            
            #expect(child.hasInheritedHidden == false)
            
            child.isHidden = true
            
            #expect(child.hasInheritedHidden == true)
        }
        
        @Test
        func updatesWhenNodeMovesToNewParent() async throws {
            let parent1 = Node()
            let parent2 = Node()
            let child = Node()
            
            parent1.isHidden = true
            parent2.isHidden = false
            child.isHidden = false
            
            parent1.addChild(child)
            #expect(child.hasInheritedHidden == true)
            
            child.move(toParent: parent2)
            #expect(child.hasInheritedHidden == false)
        }
        
        @Test
        func updatesWhenNodeRemovedFromParent() async throws {
            let parent = Node()
            let child = Node()
            
            parent.isHidden = true
            child.isHidden = false
            
            parent.addChild(child)
            #expect(child.hasInheritedHidden == true)
            
            child.removeFromParent()
            #expect(child.hasInheritedHidden == false) // Only its own hidden state
        }
        
        @Test
        func updatesWhenSubtreeMovesToNewParent() async throws {
            let root1 = Node()
            let root2 = Node()
            let level1 = Node()
            let level2 = Node()
            
            root1.isHidden = true
            root2.isHidden = false
            level1.isHidden = false
            level2.isHidden = false
            
            root1.addChild(level1)
            level1.addChild(level2)
            
            #expect(level2.hasInheritedHidden == true) // Inherits from root1 being hidden
            
            // Move level1 (with level2 as child) to root2
            level1.move(toParent: root2)
            
            #expect(level2.hasInheritedHidden == false) // Now inherits from root2 being visible
        }
    }

    @MainActor
    struct DFSRangeTests {
        @Test func singleNodeBehavior() async throws {
            let node = Node()

            // A single node should not be before or ancestor of itself
            #expect(!node.isBefore(node))
            #expect(!node.isAncestor(of: node))
        }

        @Test func parentChildDFSRanges() async throws {
            let parent = Node()
            let child = Node()

            parent.addChild(child)

            // Parent should be ancestor of child
            #expect(parent.isAncestor(of: child))
            #expect(!child.isAncestor(of: parent))

            // Parent should come before child in DFS order
            #expect(parent.isBefore(child))
            #expect(!child.isBefore(parent))
        }

        @Test func siblingDFSOrder() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()

            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)

            // Siblings should not be ancestors of each other
            #expect(!child1.isAncestor(of: child2))
            #expect(!child2.isAncestor(of: child1))
            #expect(!child2.isAncestor(of: child3))
            #expect(!child3.isAncestor(of: child2))

            // Children should be ordered by insertion order
            #expect(child1.isBefore(child2))
            #expect(child2.isBefore(child3))
            #expect(child1.isBefore(child3))
        }

        @Test func deepHierarchyDFSRanges() async throws {
            let root = Node()
            let level1 = Node()
            let level2 = Node()
            let level3 = Node()

            root.addChild(level1)
            level1.addChild(level2)
            level2.addChild(level3)

            // Each level should be contained within its parent
            #expect(root.isAncestor(of: level1))
            #expect(root.isAncestor(of: level2))
            #expect(root.isAncestor(of: level3))
            #expect(level1.isAncestor(of: level2))
            #expect(level1.isAncestor(of: level3))
            #expect(level2.isAncestor(of: level3))

            // Order should be maintained
            #expect(root.isBefore(level1))
            #expect(level1.isBefore(level2))
            #expect(level2.isBefore(level3))
        }

        @Test func complexTreeDFSRanges() async throws {
            //     root
            //    /  |  \
            //   A   B   C
            //  /   / \   \
            // D   E   F   G

            let root = Node()
            let nodeA = Node()
            let nodeB = Node()
            let nodeC = Node()
            let nodeD = Node()
            let nodeE = Node()
            let nodeF = Node()
            let nodeG = Node()

            root.addChild(nodeA)
            root.addChild(nodeB)
            root.addChild(nodeC)
            nodeA.addChild(nodeD)
            nodeB.addChild(nodeE)
            nodeB.addChild(nodeF)
            nodeC.addChild(nodeG)

            // DFS order should be: root, A, D, B, E, F, C, G
            #expect(root.isBefore(nodeA))
            #expect(nodeA.isBefore(nodeD))
            #expect(nodeD.isBefore(nodeB))
            #expect(nodeB.isBefore(nodeE))
            #expect(nodeE.isBefore(nodeF))
            #expect(nodeF.isBefore(nodeC))
            #expect(nodeC.isBefore(nodeG))

            // Ancestor relationships
            #expect(root.isAncestor(of: nodeA))
            #expect(root.isAncestor(of: nodeB))
            #expect(root.isAncestor(of: nodeC))
            #expect(root.isAncestor(of: nodeD))
            #expect(root.isAncestor(of: nodeE))
            #expect(root.isAncestor(of: nodeF))
            #expect(root.isAncestor(of: nodeG))

            #expect(nodeA.isAncestor(of: nodeD))
            #expect(nodeB.isAncestor(of: nodeE))
            #expect(nodeB.isAncestor(of: nodeF))
            #expect(nodeC.isAncestor(of: nodeG))

            // Non-ancestor relationships
            #expect(!nodeA.isAncestor(of: nodeB))
            #expect(!nodeB.isAncestor(of: nodeA))
            #expect(!nodeD.isAncestor(of: nodeE))
            #expect(!nodeE.isAncestor(of: nodeF))
        }

        @Test func insertingChildUpdatesRanges() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()

            parent.addChild(child1)

            parent.insertChild(child2, at: 0)

            // child2 should now come before child1
            #expect(child2.isBefore(child1))
            #expect(!child1.isAncestor(of: child2))
            #expect(!child2.isAncestor(of: child1))
        }

        @Test func removingChildUpdatesRanges() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let child3 = Node()

            parent.addChild(child1)
            parent.addChild(child2)
            parent.addChild(child3)

            // Remove middle child
            child2.removeFromParent()

            // Remaining children should maintain order
            #expect(child1.isBefore(child3))
            #expect(!child1.isAncestor(of: child3))
            #expect(!child3.isAncestor(of: child1))
        }

        @Test func movingNodeToNewParentUpdatesRanges() async throws {
            let root = Node()
            let parent1 = Node()
            let parent2 = Node()
            let child = Node()
            let sibling = Node()

            root.addChild(parent1)
            root.addChild(parent2)
            parent1.addChild(child)
            parent2.addChild(sibling)

            // Move child to parent2
            child.move(toParent: parent2)

            // Child should now be under parent2
            #expect(parent2.isAncestor(of: child))
            #expect(!parent1.isAncestor(of: child))

            // Order between child and sibling should be maintained
            #expect(sibling.isBefore(child)) // sibling was added first
            #expect(!sibling.isAncestor(of: child))
            #expect(!child.isAncestor(of: sibling))
        }

        @Test func isBeforeReflexivity() async throws {
            let node = Node()

            // A node should not be before itself
            #expect(!node.isBefore(node))
        }

        @Test func isAncestorReflexivity() async throws {
            let node = Node()

            // A node should not be an ancestor of itself
            #expect(!node.isAncestor(of: node))
        }

        @Test func isBeforeTransitivity() async throws {
            let parent = Node()
            let child1 = Node()
            let child2 = Node()
            let grandchild = Node()

            parent.addChild(child1)
            parent.addChild(child2)
            child1.addChild(grandchild)

            // If A is before B and B is before C, then A is before C
            #expect(child1.isBefore(grandchild))
            #expect(grandchild.isBefore(child2))
            #expect(child1.isBefore(child2))
        }

        @Test func isAncestorTransitivity() async throws {
            let root = Node()
            let level1 = Node()
            let level2 = Node()
            let level3 = Node()

            root.addChild(level1)
            level1.addChild(level2)
            level2.addChild(level3)

            // If A is ancestor of B and B is ancestor of C, then A is ancestor of C
            #expect(root.isAncestor(of: level1))
            #expect(level1.isAncestor(of: level2))
            #expect(level2.isAncestor(of: level3))
            #expect(root.isAncestor(of: level2))
            #expect(root.isAncestor(of: level3))
            #expect(level1.isAncestor(of: level3))
        }

        @Test func dfsRangeConsistencyAfterMultipleOperations() async throws {
            let root = Node()
            let nodes = (0..<10).map { _ in Node() }

            // Add all nodes
            for node in nodes {
                root.addChild(node)
            }

            // Verify initial consistency
            verifyDFSConsistency(root)

            // Remove some nodes
            nodes[2].removeFromParent()
            nodes[7].removeFromParent()

            // Verify consistency after removal
            verifyDFSConsistency(root)

            // Add new nodes
            let newNode1 = Node()
            let newNode2 = Node()
            root.insertChild(newNode1, at: 2)
            nodes[5].addChild(newNode2)

            // Verify final consistency
            verifyDFSConsistency(root)
        }

        @Test func largeDFSTree() async throws {
            // Test with a larger tree to ensure scalability
            let root = Node()
            var allNodes = [root]

            // Create a binary-ish tree
            func buildTree(_ node: Node, depth: Int, maxDepth: Int) {
                guard depth < maxDepth else { return }

                let left = Node()
                let right = Node()
                node.addChild(left)
                node.addChild(right)
                allNodes.append(left)
                allNodes.append(right)

                buildTree(left, depth: depth + 1, maxDepth: maxDepth)
                buildTree(right, depth: depth + 1, maxDepth: maxDepth)
            }

            buildTree(root, depth: 0, maxDepth: 6) // Creates 127 nodes total

            // Verify consistency
            verifyDFSConsistency(root)

            // Test some specific relationships
            let firstChild = root.children[0]
            let secondChild = root.children[1]

            #expect(firstChild.isBefore(secondChild))
            #expect(root.isAncestor(of: firstChild))
            #expect(root.isAncestor(of: secondChild))
        }

        private func verifyDFSConsistency(_ root: Node) {
            var visited = Set<ObjectIdentifier>()

            func traverse(_ node: Node) {
                let id = ObjectIdentifier(node)
                #expect(!visited.contains(id), "Node visited twice in DFS traversal")
                visited.insert(id)

                // Parent should contain all children
                for child in node.children {
                    #expect(node.isAncestor(of: child), "Parent should be ancestor of child")
                    #expect(!child.isAncestor(of: node), "Child should not be ancestor of parent")
                }

                // Siblings should not overlap and should be ordered
                for i in 0..<node.children.count {
                    for j in (i+1)..<node.children.count {
                        let child1 = node.children[i]
                        let child2 = node.children[j]

                        #expect(!child1.isAncestor(of: child2), "Siblings should not be ancestors of each other")
                        #expect(!child2.isAncestor(of: child1), "Siblings should not be ancestors of each other")
                        #expect(child1.isBefore(child2), "Earlier sibling should come before later sibling")
                    }
                }

                for child in node.children {
                    traverse(child)
                }
            }

            traverse(root)
        }
    }

    @MainActor
    struct FrameTests {
        @Test func frameForPlainNodeReturnsZeroSizeAtPosition() {
            let node = Node()
            node.position = Point(x: 50, y: 100)

            let frame = node.frame

            #expect(frame.x == 50)
            #expect(frame.y == 100)
            #expect(frame.width == 0)
            #expect(frame.height == 0)
        }

        @Test func frameForPlainNodeAtOrigin() {
            let node = Node()

            let frame = node.frame

            #expect(frame.x == 0)
            #expect(frame.y == 0)
            #expect(frame.width == 0)
            #expect(frame.height == 0)
        }

        @Test func frameForPlainNodeWithNegativePosition() {
            let node = Node()
            node.position = Point(x: -25, y: -50)

            let frame = node.frame

            #expect(frame.x == -25)
            #expect(frame.y == -50)
            #expect(frame.width == 0)
            #expect(frame.height == 0)
        }
    }

    @MainActor
    struct NodeAtPointTests {
        @Test func returnsNodeWhenPointInside() {
            let node = RectNode(size: Size(width: 100, height: 100))
            node.position = Point(x: 50, y: 50)
            node.anchorPoint = Point(x: 0.5, y: 0.5)

            let result = node.node(at:Point(x: 50, y: 50))

            #expect(result === node)
        }

        @Test func returnsSelfWhenNoChildContainsPoint() {
            let parent = Node()
            let child = RectNode(size: Size(width: 50, height: 50))
            child.position = Point(x: 100, y: 100)
            child.anchorPoint = Point(x: 0, y: 0)

            parent.addChild(child)

            // Point outside child's frame
            let result = parent.node(at:Point(x: 10, y: 10))

            #expect(result === parent)
        }

        @Test func returnsDeepestChildContainingPoint() {
            let root = Node()

            let child = RectNode(size: Size(width: 100, height: 100))
            child.position = Point(x: 0, y: 0)
            child.anchorPoint = Point(x: 0, y: 0)

            let grandchild = RectNode(size: Size(width: 50, height: 50))
            grandchild.position = Point(x: 10, y: 10)
            grandchild.anchorPoint = Point(x: 0, y: 0)

            root.addChild(child)
            child.addChild(grandchild)

            // Point inside grandchild
            let result = root.node(at:Point(x: 20, y: 20))

            #expect(result === grandchild)
        }

        @Test func skipsHiddenNodes() {
            let parent = Node()

            let visibleChild = RectNode(size: Size(width: 100, height: 100))
            visibleChild.position = Point(x: 0, y: 0)
            visibleChild.anchorPoint = Point(x: 0, y: 0)

            let hiddenChild = RectNode(size: Size(width: 100, height: 100))
            hiddenChild.position = Point(x: 0, y: 0)
            hiddenChild.anchorPoint = Point(x: 0, y: 0)
            hiddenChild.isHidden = true

            parent.addChild(visibleChild)
            parent.addChild(hiddenChild)

            let result = parent.node(at:Point(x: 50, y: 50))

            #expect(result === visibleChild)
        }

        @Test func skipsNodesWithZeroAlpha() {
            let parent = Node()

            let visibleChild = RectNode(size: Size(width: 100, height: 100))
            visibleChild.position = Point(x: 0, y: 0)
            visibleChild.anchorPoint = Point(x: 0, y: 0)

            let transparentChild = RectNode(size: Size(width: 100, height: 100))
            transparentChild.position = Point(x: 0, y: 0)
            transparentChild.anchorPoint = Point(x: 0, y: 0)
            transparentChild.alpha = 0

            parent.addChild(visibleChild)
            parent.addChild(transparentChild)

            let result = parent.node(at: Point(x: 50, y: 50))

            #expect(result === visibleChild)
        }

        @Test func prefersLaterChildrenWhenOverlapping() {
            let parent = Node()

            let child1 = RectNode(size: Size(width: 100, height: 100))
            child1.name = "child1"
            child1.position = Point(x: 0, y: 0)
            child1.anchorPoint = Point(x: 0, y: 0)

            let child2 = RectNode(size: Size(width: 100, height: 100))
            child2.name = "child2"
            child2.position = Point(x: 0, y: 0)
            child2.anchorPoint = Point(x: 0, y: 0)

            parent.addChild(child1)
            parent.addChild(child2)

            // Both children overlap at this point, should return child2 (added later, on top)
            let result = parent.node(at:Point(x: 50, y: 50))

            #expect(result === child2)
        }
    }

    @MainActor
    struct NodesAtPointTests {
        @Test func returnsEmptyArrayWhenNoNodesContainPoint() {
            let parent = Node()
            let child = RectNode(size: Size(width: 50, height: 50))
            child.position = Point(x: 100, y: 100)
            child.anchorPoint = Point(x: 0, y: 0)

            parent.addChild(child)

            let result = parent.nodes(at: Point(x: 10, y: 10))

            #expect(result.isEmpty)
        }

        @Test func returnsSingleNodeContainingPoint() {
            let node = RectNode(size: Size(width: 100, height: 100))
            node.position = Point(x: 50, y: 50)
            node.anchorPoint = Point(x: 0.5, y: 0.5)

            let result = node.nodes(at: Point(x: 50, y: 50))

            #expect(result.count == 1)
            #expect(result[0] === node)
        }

        @Test func returnsAllOverlappingNodes() {
            let parent = Node()

            let child1 = RectNode(size: Size(width: 100, height: 100))
            child1.name = "child1"
            child1.position = Point(x: 0, y: 0)
            child1.anchorPoint = Point(x: 0, y: 0)

            let child2 = RectNode(size: Size(width: 100, height: 100))
            child2.name = "child2"
            child2.position = Point(x: 0, y: 0)
            child2.anchorPoint = Point(x: 0, y: 0)

            parent.addChild(child1)
            parent.addChild(child2)

            let result = parent.nodes(at: Point(x: 50, y: 50))

            #expect(result.count == 2)
            #expect(result.contains(where: { $0 === child1 }))
            #expect(result.contains(where: { $0 === child2 }))
        }

        @Test func returnsNodesInDepthOrder() {
            let root = Node()

            let child = RectNode(size: Size(width: 100, height: 100))
            child.name = "child"
            child.position = Point(x: 0, y: 0)
            child.anchorPoint = Point(x: 0, y: 0)

            let grandchild = RectNode(size: Size(width: 50, height: 50))
            grandchild.name = "grandchild"
            grandchild.position = Point(x: 10, y: 10)
            grandchild.anchorPoint = Point(x: 0, y: 0)

            root.addChild(child)
            child.addChild(grandchild)

            // Point inside both child and grandchild
            let result = root.nodes(at: Point(x: 20, y: 20))

            #expect(result.count == 2)
            // Deepest first
            #expect(result[0] === grandchild)
            #expect(result[1] === child)
        }

        @Test func skipsHiddenNodes() {
            let parent = Node()

            let visibleChild = RectNode(size: Size(width: 100, height: 100))
            visibleChild.name = "visible"
            visibleChild.position = Point(x: 0, y: 0)
            visibleChild.anchorPoint = Point(x: 0, y: 0)

            let hiddenChild = RectNode(size: Size(width: 100, height: 100))
            hiddenChild.name = "hidden"
            hiddenChild.position = Point(x: 0, y: 0)
            hiddenChild.anchorPoint = Point(x: 0, y: 0)
            hiddenChild.isHidden = true

            parent.addChild(visibleChild)
            parent.addChild(hiddenChild)

            let result = parent.nodes(at: Point(x: 50, y: 50))

            #expect(result.count == 1)
            #expect(result[0] === visibleChild)
        }

        @Test func skipsNodesWithZeroAlpha() {
            let parent = Node()

            let visibleChild = RectNode(size: Size(width: 100, height: 100))
            visibleChild.name = "visible"
            visibleChild.position = Point(x: 0, y: 0)
            visibleChild.anchorPoint = Point(x: 0, y: 0)

            let transparentChild = RectNode(size: Size(width: 100, height: 100))
            transparentChild.name = "transparent"
            transparentChild.position = Point(x: 0, y: 0)
            transparentChild.anchorPoint = Point(x: 0, y: 0)
            transparentChild.alpha = 0

            parent.addChild(visibleChild)
            parent.addChild(transparentChild)

            let result = parent.nodes(at: Point(x: 50, y: 50))

            #expect(result.count == 1)
            #expect(result[0] === visibleChild)
        }

        @Test func doesNotIncludePlainNodesWithZeroFrame() {
            let parent = Node()
            parent.position = Point(x: 50, y: 50)

            let child = RectNode(size: Size(width: 100, height: 100))
            child.position = Point(x: 0, y: 0)
            child.anchorPoint = Point(x: 0.5, y: 0.5)

            parent.addChild(child)

            // Point at parent's position but inside child
            let result = parent.nodes(at: Point(x: 0, y: 0))

            // Only child should be included, not parent (which has zero-size frame)
            #expect(result.count == 1)
            #expect(result[0] === child)
        }
    }

    @MainActor
    struct CalculateAccumulatedFrameTests {
        @Test func accumulatedFrameForSingleNodeEqualsFrame() {
            let node = Node()
            node.position = Point(x: 10, y: 20)

            let accumulated = node.calculateAccumulatedFrame()
            let frame = node.frame

            #expect(accumulated == frame)
        }

        @Test func accumulatedFrameIncludesChildFrame() {
            let parent = Node()
            parent.position = Point(x: 0, y: 0)

            let child = RectNode(size: Size(width: 100, height: 50))
            child.position = Point(x: 10, y: 20)
            child.anchorPoint = Point(x: 0, y: 0)

            parent.addChild(child)

            let accumulated = parent.calculateAccumulatedFrame()

            // Parent has zero size at origin, child is at (10, 20) with size (100, 50)
            // Union should be the child's frame
            #expect(accumulated.x == 10)
            #expect(accumulated.y == 20)
            #expect(accumulated.width == 100)
            #expect(accumulated.height == 50)
        }

        @Test func accumulatedFrameIncludesMultipleChildren() {
            let parent = Node()
            parent.position = Point(x: 0, y: 0)

            let child1 = RectNode(size: Size(width: 50, height: 50))
            child1.position = Point(x: 0, y: 0)
            child1.anchorPoint = Point(x: 0, y: 0)

            let child2 = RectNode(size: Size(width: 50, height: 50))
            child2.position = Point(x: 100, y: 100)
            child2.anchorPoint = Point(x: 0, y: 0)

            parent.addChild(child1)
            parent.addChild(child2)

            let accumulated = parent.calculateAccumulatedFrame()

            // Child1: (0,0) to (50,50)
            // Child2: (100,100) to (150,150)
            // Union: (0,0) to (150,150)
            #expect(accumulated.x == 0)
            #expect(accumulated.y == 0)
            #expect(accumulated.width == 150)
            #expect(accumulated.height == 150)
        }

        @Test func accumulatedFrameIncludesGrandchildren() {
            let root = Node()
            root.position = Point(x: 0, y: 0)

            let child = Node()
            child.position = Point(x: 10, y: 10)

            let grandchild = RectNode(size: Size(width: 30, height: 20))
            grandchild.position = Point(x: 5, y: 5)
            grandchild.anchorPoint = Point(x: 0, y: 0)

            root.addChild(child)
            child.addChild(grandchild)

            let accumulated = root.calculateAccumulatedFrame()

            // Grandchild is at (5, 5) in child's space
            // Child is at (10, 10) in root's space
            // Grandchild in root's space: (10 + 5, 10 + 5) = (15, 15)
            // Frame: (15, 15) to (45, 35)
            #expect(accumulated.x == 15)
            #expect(accumulated.y == 15)
            #expect(accumulated.width == 30)
            #expect(accumulated.height == 20)
        }

        @Test func accumulatedFrameAccountsForParentScale() {
            let parent = Node()
            parent.position = Point(x: 0, y: 0)
            parent.setScale(2.0)

            let child = RectNode(size: Size(width: 50, height: 25))
            child.position = Point(x: 10, y: 10)
            child.anchorPoint = Point(x: 0, y: 0)

            parent.addChild(child)

            let accumulated = parent.calculateAccumulatedFrame()

            // Child at (10, 10) with size (50, 25) in parent space
            // After parent scale of 2: position (20, 20), size (100, 50)
            #expect(accumulated.x == 20)
            #expect(accumulated.y == 20)
            #expect(accumulated.width == 100)
            #expect(accumulated.height == 50)
        }

        @Test func accumulatedFrameAccountsForParentPosition() {
            let parent = Node()
            parent.position = Point(x: 100, y: 200)

            let child = RectNode(size: Size(width: 50, height: 50))
            child.position = Point(x: 10, y: 10)
            child.anchorPoint = Point(x: 0, y: 0)

            parent.addChild(child)

            let accumulated = parent.calculateAccumulatedFrame()

            // Child at (10, 10) in parent space
            // Parent at (100, 200)
            // Child in grandparent space: (110, 210)
            #expect(accumulated.x == 110)
            #expect(accumulated.y == 210)
            #expect(accumulated.width == 50)
            #expect(accumulated.height == 50)
        }

        @Test func accumulatedFrameWithNoChildren() {
            let node = RectNode(size: Size(width: 100, height: 50))
            node.position = Point(x: 25, y: 25)
            node.anchorPoint = Point(x: 0.5, y: 0.5)

            let accumulated = node.calculateAccumulatedFrame()
            let frame = node.frame

            #expect(accumulated == frame)
        }

        @Test func accumulatedFrameWithCenteredAnchorPoint() {
            let parent = Node()
            parent.position = Point(x: 0, y: 0)

            let child = RectNode(size: Size(width: 100, height: 100))
            child.position = Point(x: 50, y: 50)
            child.anchorPoint = Point(x: 0.5, y: 0.5) // Centered

            parent.addChild(child)

            let accumulated = parent.calculateAccumulatedFrame()

            // Child centered at (50, 50) with size (100, 100)
            // Frame origin: (50 - 50, 50 - 50) = (0, 0)
            #expect(accumulated.x == 0)
            #expect(accumulated.y == 0)
            #expect(accumulated.width == 100)
            #expect(accumulated.height == 100)
        }

        @Test func accumulatedFrameAccountsForParentRotation() {
            let parent = Node()
            parent.position = Point(x: 0, y: 0)
            parent.zRotation = .pi / 2  // 90 degrees

            let child = RectNode(size: Size(width: 100, height: 50))
            child.position = Point(x: 50, y: 0)
            child.anchorPoint = Point(x: 0.5, y: 0.5)

            parent.addChild(child)

            let accumulated = parent.calculateAccumulatedFrame()

            // Child's frame in parent space: centered at (50, 0) with size (100, 50)
            // So child frame is (0, -25) to (100, 25)
            // After parent's 90° rotation, the bounding box changes:
            // The child frame quad corners get rotated, resulting in a different bounding box
            // Width and height swap due to rotation
            #expect(accumulated.width.isApproximatelyEqual(to: 50))
            #expect(accumulated.height.isApproximatelyEqual(to: 100))
        }

        @Test func accumulatedFrameAccountsForParentRotationAndScale() {
            let parent = Node()
            parent.position = Point(x: 100, y: 100)
            parent.zRotation = .pi / 4  // 45 degrees
            parent.setScale(2.0)

            let child = RectNode(size: Size(width: 50, height: 50))
            child.position = Point(x: 25, y: 0)
            child.anchorPoint = Point(x: 0.5, y: 0.5)

            parent.addChild(child)

            let accumulated = parent.calculateAccumulatedFrame()

            // Child's frame in parent space: centered at (25, 0) with size (50, 50)
            // So child frame is (0, -25) to (50, 25)
            // After parent's scale of 2 and 45° rotation:
            // - Scaled: (0, -50) to (100, 50)
            // - Rotated 45°: bounding box expands to diagonal
            let scaledDiagonal = 100 * sqrt(2.0)  // diagonal of scaled 100x100 square
            #expect(accumulated.width.isApproximatelyEqual(to: scaledDiagonal, absoluteTolerance: 1e-10))
            #expect(accumulated.height.isApproximatelyEqual(to: scaledDiagonal, absoluteTolerance: 1e-10))
        }
    }

    @MainActor
    struct ConvertFromNodeTests {
        @Test func convertFromSelfReturnsOriginalPoint() {
            let node = Node()
            node.position = Point(x: 100, y: 200)

            let point = Point(x: 10, y: 20)
            let result = node.convert(point, from: node)

            #expect(result.x.isApproximatelyEqual(to: point.x))
            #expect(result.y.isApproximatelyEqual(to: point.y))
        }

        @Test func convertFromChildWithTranslation() {
            let parent = Node()
            parent.position = Point(x: 50, y: 100)

            let child = Node()
            child.position = Point(x: 20, y: 30)

            parent.addChild(child)

            // Point (5, 10) in child's local space
            // Child is at (20, 30) in parent space
            // So point should be at (5 + 20, 10 + 30) = (25, 40) in parent space
            let result = parent.convert(Point(x: 5, y: 10), from: child)

            #expect(result.x.isApproximatelyEqual(to: 25))
            #expect(result.y.isApproximatelyEqual(to: 40))
        }

        @Test func convertFromParentWithTranslation() {
            let parent = Node()
            parent.position = Point(x: 50, y: 100)

            let child = Node()
            child.position = Point(x: 20, y: 30)

            parent.addChild(child)

            // Point (25, 40) in parent's local space
            // Child is at (20, 30) in parent space
            // So point should be at (25 - 20, 40 - 30) = (5, 10) in child space
            let result = child.convert(Point(x: 25, y: 40), from: parent)

            #expect(result.x.isApproximatelyEqual(to: 5))
            #expect(result.y.isApproximatelyEqual(to: 10))
        }

        @Test func convertFromSiblingWithTranslation() {
            let parent = Node()

            let child1 = Node()
            child1.position = Point(x: 10, y: 20)

            let child2 = Node()
            child2.position = Point(x: 50, y: 60)

            parent.addChild(child1)
            parent.addChild(child2)

            // Point (5, 5) in child1's local space
            // In parent space: (5 + 10, 5 + 20) = (15, 25)
            // In child2's local space: (15 - 50, 25 - 60) = (-35, -35)
            let result = child2.convert(Point(x: 5, y: 5), from: child1)

            #expect(result.x.isApproximatelyEqual(to: -35))
            #expect(result.y.isApproximatelyEqual(to: -35))
        }

        @Test func convertFromNodeWithScale() {
            let parent = Node()
            parent.setScale(2.0)

            let child = Node()
            child.position = Point(x: 10, y: 10)

            parent.addChild(child)

            // Point (5, 5) in child's local space
            // Child's worldTransform: parent.worldTransform * child.localTransform
            // = scale(2) * translate(10, 10)
            // Point in world: scale(2) * (translate(10,10) * (5,5))
            // = scale(2) * (15, 15) = (30, 30)
            // Convert back to parent: (30, 30) / 2 = (15, 15)
            let result = parent.convert(Point(x: 5, y: 5), from: child)

            #expect(result.x.isApproximatelyEqual(to: 15))
            #expect(result.y.isApproximatelyEqual(to: 15))
        }

        @Test func convertFromNodeWithRotation() {
            let parent = Node()
            parent.zRotation = .pi / 2  // 90 degrees

            let child = Node()
            child.position = Point(x: 10, y: 0)

            parent.addChild(child)

            // Point (0, 0) in child's local space (child's origin)
            // Child is at (10, 0) in parent's unrotated space
            // After parent rotation of 90°, in parent's local space child position stays (10, 0)
            let result = parent.convert(Point(x: 0, y: 0), from: child)

            #expect(result.x.isApproximatelyEqual(to: 10))
            #expect(result.y.isApproximatelyEqual(to: 0))
        }

        @Test func convertThroughDeepHierarchy() {
            let root = Node()
            root.position = Point(x: 100, y: 100)

            let level1 = Node()
            level1.position = Point(x: 10, y: 20)

            let level2 = Node()
            level2.position = Point(x: 5, y: 10)

            let level3 = Node()
            level3.position = Point(x: 2, y: 3)

            root.addChild(level1)
            level1.addChild(level2)
            level2.addChild(level3)

            // Point (1, 1) in level3
            // In level2: (1 + 2, 1 + 3) = (3, 4)
            // In level1: (3 + 5, 4 + 10) = (8, 14)
            // In root: (8 + 10, 14 + 20) = (18, 34)
            let result = root.convert(Point(x: 1, y: 1), from: level3)

            #expect(result.x.isApproximatelyEqual(to: 18))
            #expect(result.y.isApproximatelyEqual(to: 34))
        }
    }

    @MainActor
    struct ConvertToNodeTests {
        @Test func convertToSelfReturnsOriginalPoint() {
            let node = Node()
            node.position = Point(x: 100, y: 200)

            let point = Point(x: 10, y: 20)
            let result = node.convert(point, to: node)

            #expect(result.x.isApproximatelyEqual(to: point.x))
            #expect(result.y.isApproximatelyEqual(to: point.y))
        }

        @Test func convertToChildWithTranslation() {
            let parent = Node()
            parent.position = Point(x: 50, y: 100)

            let child = Node()
            child.position = Point(x: 20, y: 30)

            parent.addChild(child)

            // Point (25, 40) in parent's local space
            // Child is at (20, 30) in parent space
            // So point should be at (25 - 20, 40 - 30) = (5, 10) in child space
            let result = parent.convert(Point(x: 25, y: 40), to: child)

            #expect(result.x.isApproximatelyEqual(to: 5))
            #expect(result.y.isApproximatelyEqual(to: 10))
        }

        @Test func convertToParentWithTranslation() {
            let parent = Node()
            parent.position = Point(x: 50, y: 100)

            let child = Node()
            child.position = Point(x: 20, y: 30)

            parent.addChild(child)

            // Point (5, 10) in child's local space
            // Child is at (20, 30) in parent space
            // So point should be at (5 + 20, 10 + 30) = (25, 40) in parent space
            let result = child.convert(Point(x: 5, y: 10), to: parent)

            #expect(result.x.isApproximatelyEqual(to: 25))
            #expect(result.y.isApproximatelyEqual(to: 40))
        }

        @Test func convertToSiblingWithTranslation() {
            let parent = Node()

            let child1 = Node()
            child1.position = Point(x: 10, y: 20)

            let child2 = Node()
            child2.position = Point(x: 50, y: 60)

            parent.addChild(child1)
            parent.addChild(child2)

            // Point (5, 5) in child1's local space
            // In parent space: (5 + 10, 5 + 20) = (15, 25)
            // In child2's local space: (15 - 50, 25 - 60) = (-35, -35)
            let result = child1.convert(Point(x: 5, y: 5), to: child2)

            #expect(result.x.isApproximatelyEqual(to: -35))
            #expect(result.y.isApproximatelyEqual(to: -35))
        }

        @Test func convertFromAndToAreInverses() {
            let parent = Node()
            parent.position = Point(x: 50, y: 100)
            parent.setScale(1.5)
            parent.zRotation = .pi / 4

            let child = Node()
            child.position = Point(x: 20, y: 30)
            child.setScale(0.8)

            parent.addChild(child)

            let originalPoint = Point(x: 15, y: 25)

            // Convert from child to parent, then back to child
            let inParent = parent.convert(originalPoint, from: child)
            let backToChild = parent.convert(inParent, to: child)

            #expect(backToChild.x.isApproximatelyEqual(to: originalPoint.x, absoluteTolerance: 1e-13))
            #expect(backToChild.y.isApproximatelyEqual(to: originalPoint.y, absoluteTolerance: 1e-13))
        }

        @Test func convertToThroughDeepHierarchy() {
            let root = Node()
            root.position = Point(x: 100, y: 100)

            let level1 = Node()
            level1.position = Point(x: 10, y: 20)

            let level2 = Node()
            level2.position = Point(x: 5, y: 10)

            let level3 = Node()
            level3.position = Point(x: 2, y: 3)

            root.addChild(level1)
            level1.addChild(level2)
            level2.addChild(level3)

            // Point (18, 34) in root
            // In level1: (18 - 10, 34 - 20) = (8, 14)
            // In level2: (8 - 5, 14 - 10) = (3, 4)
            // In level3: (3 - 2, 4 - 3) = (1, 1)
            let result = root.convert(Point(x: 18, y: 34), to: level3)

            #expect(result.x.isApproximatelyEqual(to: 1))
            #expect(result.y.isApproximatelyEqual(to: 1))
        }
    }
}
