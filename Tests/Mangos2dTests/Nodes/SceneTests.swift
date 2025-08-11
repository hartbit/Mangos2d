import Testing
import Foundation
import SDL
import Mockable
@testable import Mangos2d

struct SceneTests {
    @MainActor
    struct RenderTests {
        @Test
        func drawableNodesRenderInZPositionOrder() throws {
            let scene = Scene()
            var renderOrder: [String] = []

            let mockNode1 = MockDrawableNode(id: "node3", zPosition: 3) { renderOrder.append($0) }
            let mockNode2 = MockDrawableNode(id: "node1", zPosition: 1) { renderOrder.append($0) }
            let mockNode3 = MockDrawableNode(id: "node2", zPosition: 2) { renderOrder.append($0) }

            scene.addChild(mockNode1)
            scene.addChild(mockNode2)
            scene.addChild(mockNode3)

            let renderer = MockRenderer()
            given(renderer).setDrawColor(.any).willReturn()
            given(renderer).clear().willReturn()
            given(renderer).present().willReturn()

            scene.render(with: renderer)

            #expect(renderOrder == ["node1", "node2", "node3"])
        }

        @Test
        func drawableNodesWithSameZPositionRenderInChildOrder() throws {
            let scene = Scene()
            var renderOrder: [String] = []

            let mockNode1 = MockDrawableNode(id: "first", zPosition: 1) { renderOrder.append($0) }
            let mockNode2 = MockDrawableNode(id: "second", zPosition: 1) { renderOrder.append($0) }
            let mockNode3 = MockDrawableNode(id: "third", zPosition: 1) { renderOrder.append($0) }

            scene.addChild(mockNode1)
            scene.addChild(mockNode2)
            scene.addChild(mockNode3)

            let renderer = MockRenderer()
            given(renderer).setDrawColor(.any).willReturn()
            given(renderer).clear().willReturn()
            given(renderer).present().willReturn()

            scene.render(with: renderer)

            #expect(renderOrder == ["first", "second", "third"])
        }

        @Test
        func hierarchyRenderAncestorsBeforeDescendants() throws {
            let scene = Scene()
            var renderOrder: [String] = []

            let parent = MockDrawableNode(id: "parent", zPosition: 1) { renderOrder.append($0) }
            let child = MockDrawableNode(id: "child", zPosition: 1) { renderOrder.append($0) }

            scene.addChild(parent)
            parent.addChild(child)

            let renderer = MockRenderer()
            given(renderer).setDrawColor(.any).willReturn()
            given(renderer).clear().willReturn()
            given(renderer).present().willReturn()

            scene.render(with: renderer)

            #expect(renderOrder == ["parent", "child"])
        }

        @Test
        func worldZPositionDeterminesRenderOrder() throws {
            let scene = Scene()
            var renderOrder: [String] = []

            let parent = MockDrawableNode(id: "parent", zPosition: 2) { renderOrder.append($0) }
            let child = MockDrawableNode(id: "child", zPosition: 3) { renderOrder.append($0) }
            let grandchild = MockDrawableNode(id: "grandchild", zPosition: 1) { renderOrder.append($0) }

            scene.addChild(parent)
            parent.addChild(child)
            child.addChild(grandchild)

            let renderer = MockRenderer()
            given(renderer).setDrawColor(.any).willReturn()
            given(renderer).clear().willReturn()
            given(renderer).present().willReturn()

            scene.render(with: renderer)

            // worldZ: parent=2, child=5(2+3), grandchild=6(2+3+1)
            #expect(renderOrder == ["parent", "child", "grandchild"])
        }

        @Test
        func mixedHierarchyAndZPositionsRenderCorrectly() throws {
            let scene = Scene()
            var renderOrder: [String] = []

            let lowZNode = MockDrawableNode(id: "lowZ", zPosition: 1) { renderOrder.append($0) }
            let parent = MockDrawableNode(id: "parent", zPosition: 3) { renderOrder.append($0) }
            let child = MockDrawableNode(id: "child", zPosition: -1) { renderOrder.append($0) } // worldZ = 2
            let highZNode = MockDrawableNode(id: "highZ", zPosition: 5) { renderOrder.append($0) }

            scene.addChild(lowZNode)
            scene.addChild(parent)
            parent.addChild(child)
            scene.addChild(highZNode)

            let renderer = MockRenderer()
            given(renderer).setDrawColor(.any).willReturn()
            given(renderer).clear().willReturn()
            given(renderer).present().willReturn()

            scene.render(with: renderer)

            // worldZ: lowZ=1, child=2(3-1), parent=3, highZ=5
            #expect(renderOrder == ["lowZ", "child", "parent", "highZ"])
        }

        @Test
        func nonDrawableNodesDoNotRender() throws {
            let scene = Scene()
            var renderOrder: [String] = []

            let regularNode = Node()
            let drawableNode = MockDrawableNode(id: "drawable", zPosition: 1) { renderOrder.append($0) }

            scene.addChild(regularNode)
            scene.addChild(drawableNode)

            let renderer = MockRenderer()
            given(renderer).setDrawColor(.any).willReturn()
            given(renderer).clear().willReturn()
            given(renderer).present().willReturn()

            scene.render(with: renderer)

            #expect(renderOrder == ["drawable"])
        }
        
        @Test
        func renderCallsSDLMethodsInCorrectOrder() throws {
            var callOrder: [String] = []

            let scene = Scene()
            scene.backgroundColor = Color(red: 0.2, green: 0.4, blue: 0.8, alpha: 1.0)
            scene.addChild(MockDrawableNode(id: "test", zPosition: 1) { _ in callOrder.append("nodeRender") })

            let mockRenderer = MockRenderer()
            given(mockRenderer).setDrawColor(.any).willReturn()
            when(mockRenderer).setDrawColor(.any).perform { callOrder.append("setDrawColor") }
            given(mockRenderer).clear().willReturn()
            when(mockRenderer).clear().perform { callOrder.append("clear") }
            given(mockRenderer).present().willReturn()
            when(mockRenderer).present().perform { callOrder.append("present") }

            scene.render(with: mockRenderer)

            verify(mockRenderer).setDrawColor(.value(scene.backgroundColor)).called(1)
            verify(mockRenderer).clear().called(1)
            verify(mockRenderer).present().called(1)
            #expect(callOrder == ["setDrawColor", "clear", "nodeRender", "present"])
        }

        @Test
        func hiddenNodesAreNotRendered() throws {
            let scene = Scene()
            var renderOrder: [String] = []

            let visibleNode = MockDrawableNode(id: "visible", zPosition: 1) { renderOrder.append($0) }
            let hiddenNode = MockDrawableNode(id: "hidden", zPosition: 2) { renderOrder.append($0) }
            
            visibleNode.isHidden = false
            hiddenNode.isHidden = true

            scene.addChild(visibleNode)
            scene.addChild(hiddenNode)

            let renderer = MockRenderer()
            given(renderer).setDrawColor(.any).willReturn()
            given(renderer).clear().willReturn()
            given(renderer).present().willReturn()

            scene.render(with: renderer)

            #expect(renderOrder == ["visible"]) // Only visible node should render
        }

        @Test
        func nodesWithHiddenParentsAreNotRendered() throws {
            let scene = Scene()
            var renderOrder: [String] = []

            let hiddenParent = Node()
            let visibleChild = MockDrawableNode(id: "child", zPosition: 1) { renderOrder.append($0) }
            let visibleSibling = MockDrawableNode(id: "sibling", zPosition: 2) { renderOrder.append($0) }
            
            hiddenParent.isHidden = true
            visibleChild.isHidden = false
            visibleSibling.isHidden = false

            scene.addChild(hiddenParent)
            scene.addChild(visibleSibling)
            hiddenParent.addChild(visibleChild)

            let renderer = MockRenderer()
            given(renderer).setDrawColor(.any).willReturn()
            given(renderer).clear().willReturn()
            given(renderer).present().willReturn()

            scene.render(with: renderer)

            #expect(renderOrder == ["sibling"]) // Only sibling should render, child is hidden by parent
        }
    }
}

private class MockDrawableNode: Node, DrawableNode {
    var anchorPoint: Point = .zero
    let size: Size = Size(width: 10, height: 10)
    private let id: String
    private let onRender: (String) -> Void
    
    init(id: String, zPosition: Double, onRender: @escaping (String) -> Void) {
        self.id = id
        self.onRender = onRender
        super.init()
        self.zPosition = zPosition
    }
    
    func render<R: Renderer>(with renderer: R) {
        onRender(id)
    }
}
