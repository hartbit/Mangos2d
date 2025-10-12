import Testing
import Foundation
import SDL
import Mockable
@testable import Mangos2d

struct SceneTests {
//    @MainActor
//    struct RenderTests {
//        @Test
//        func renderableNodesRenderInZPositionOrder() throws {
//            let scene = Scene()
//            var renderOrder: [String] = []
//
//            let mockNode1 = MockDrawableNode(id: "node3", zPosition: 3) { renderOrder.append($0) }
//            let mockNode2 = MockDrawableNode(id: "node1", zPosition: 1) { renderOrder.append($0) }
//            let mockNode3 = MockDrawableNode(id: "node2", zPosition: 2) { renderOrder.append($0) }
//
//            scene.addChild(mockNode1)
//            scene.addChild(mockNode2)
//            scene.addChild(mockNode3)
//
//            let renderer = MockRenderer()
//            given(renderer).setDrawColor(.any).willReturn()
//            given(renderer).clear().willReturn()
//            given(renderer).present().willReturn()
//
//            scene.render(with: renderer)
//
//            #expect(renderOrder == ["node1", "node2", "node3"])
//        }
//
//        @Test
//        func renderableNodesWithSameZPositionRenderInChildOrder() throws {
//            let scene = Scene()
//            var renderOrder: [String] = []
//
//            let mockNode1 = MockDrawableNode(id: "first", zPosition: 1) { renderOrder.append($0) }
//            let mockNode2 = MockDrawableNode(id: "second", zPosition: 1) { renderOrder.append($0) }
//            let mockNode3 = MockDrawableNode(id: "third", zPosition: 1) { renderOrder.append($0) }
//
//            scene.addChild(mockNode1)
//            scene.addChild(mockNode2)
//            scene.addChild(mockNode3)
//
//            let renderer = MockRenderer()
//            given(renderer).setDrawColor(.any).willReturn()
//            given(renderer).clear().willReturn()
//            given(renderer).present().willReturn()
//
//            scene.render(with: renderer)
//
//            #expect(renderOrder == ["first", "second", "third"])
//        }
//
//        @Test
//        func hierarchyRenderAncestorsBeforeDescendants() throws {
//            let scene = Scene()
//            var renderOrder: [String] = []
//
//            let parent = MockDrawableNode(id: "parent", zPosition: 1) { renderOrder.append($0) }
//            let child = MockDrawableNode(id: "child", zPosition: 1) { renderOrder.append($0) }
//
//            scene.addChild(parent)
//            parent.addChild(child)
//
//            let renderer = MockRenderer()
//            given(renderer).setDrawColor(.any).willReturn()
//            given(renderer).clear().willReturn()
//            given(renderer).present().willReturn()
//
//            scene.render(with: renderer)
//
//            #expect(renderOrder == ["parent", "child"])
//        }
//
//        @Test
//        func worldZPositionDeterminesRenderOrder() throws {
//            let scene = Scene()
//            var renderOrder: [String] = []
//
//            let parent = MockDrawableNode(id: "parent", zPosition: 2) { renderOrder.append($0) }
//            let child = MockDrawableNode(id: "child", zPosition: 3) { renderOrder.append($0) }
//            let grandchild = MockDrawableNode(id: "grandchild", zPosition: 1) { renderOrder.append($0) }
//
//            scene.addChild(parent)
//            parent.addChild(child)
//            child.addChild(grandchild)
//
//            let renderer = MockRenderer()
//            given(renderer).setDrawColor(.any).willReturn()
//            given(renderer).clear().willReturn()
//            given(renderer).present().willReturn()
//
//            scene.render(with: renderer)
//
//            // worldZ: parent=2, child=5(2+3), grandchild=6(2+3+1)
//            #expect(renderOrder == ["parent", "child", "grandchild"])
//        }
//
//        @Test
//        func mixedHierarchyAndZPositionsRenderCorrectly() throws {
//            let scene = Scene()
//            var renderOrder: [String] = []
//
//            let lowZNode = MockDrawableNode(id: "lowZ", zPosition: 1) { renderOrder.append($0) }
//            let parent = MockDrawableNode(id: "parent", zPosition: 3) { renderOrder.append($0) }
//            let child = MockDrawableNode(id: "child", zPosition: -1) { renderOrder.append($0) } // worldZ = 2
//            let highZNode = MockDrawableNode(id: "highZ", zPosition: 5) { renderOrder.append($0) }
//
//            scene.addChild(lowZNode)
//            scene.addChild(parent)
//            parent.addChild(child)
//            scene.addChild(highZNode)
//
//            let renderer = MockRenderer()
//            given(renderer).setDrawColor(.any).willReturn()
//            given(renderer).clear().willReturn()
//            given(renderer).present().willReturn()
//
//            scene.render(with: renderer)
//
//            // worldZ: lowZ=1, child=2(3-1), parent=3, highZ=5
//            #expect(renderOrder == ["lowZ", "child", "parent", "highZ"])
//        }
//
//        @Test
//        func nonRenderableNodesDoNotRender() throws {
//            let scene = Scene()
//            var renderOrder: [String] = []
//
//            let regularNode = Node()
//            let renderableNode = MockDrawableNode(id: "renderable", zPosition: 1) { renderOrder.append($0) }
//
//            scene.addChild(regularNode)
//            scene.addChild(renderableNode)
//
//            let renderer = MockRenderer()
//            given(renderer).setDrawColor(.any).willReturn()
//            given(renderer).clear().willReturn()
//            given(renderer).present().willReturn()
//
//            scene.render(with: renderer)
//
//            #expect(renderOrder == ["renderable"])
//        }
//        
//        @Test
//        func renderCallsSDLMethodsInCorrectOrder() throws {
//            var callOrder: [String] = []
//
//            let scene = Scene()
//            scene.backgroundColor = Color(red: 0.2, green: 0.4, blue: 0.8, alpha: 1.0)
//            scene.addChild(MockDrawableNode(id: "test", zPosition: 1) { _ in callOrder.append("nodeRender") })
//
//            let mockRenderer = MockRenderer()
//            given(mockRenderer).setDrawColor(.any).willReturn()
//            when(mockRenderer).setDrawColor(.any).perform { callOrder.append("setDrawColor") }
//            given(mockRenderer).clear().willReturn()
//            when(mockRenderer).clear().perform { callOrder.append("clear") }
//            given(mockRenderer).present().willReturn()
//            when(mockRenderer).present().perform { callOrder.append("present") }
//
//            scene.render(with: mockRenderer)
//
//            verify(mockRenderer).setDrawColor(.value(scene.backgroundColor)).called(1)
//            verify(mockRenderer).clear().called(1)
//            verify(mockRenderer).present().called(1)
//            #expect(callOrder == ["setDrawColor", "clear", "nodeRender", "present"])
//        }
//
//        @Test
//        func hiddenNodesAreNotRendered() throws {
//            let scene = Scene()
//            var renderOrder: [String] = []
//
//            let visibleNode = MockDrawableNode(id: "visible", zPosition: 1) { renderOrder.append($0) }
//            let hiddenNode = MockDrawableNode(id: "hidden", zPosition: 2) { renderOrder.append($0) }
//            
//            visibleNode.isHidden = false
//            hiddenNode.isHidden = true
//
//            scene.addChild(visibleNode)
//            scene.addChild(hiddenNode)
//
//            let renderer = MockRenderer()
//            given(renderer).setDrawColor(.any).willReturn()
//            given(renderer).clear().willReturn()
//            given(renderer).present().willReturn()
//
//            scene.render(with: renderer)
//
//            #expect(renderOrder == ["visible"]) // Only visible node should render
//        }
//
//        @Test
//        func nodesWithHiddenParentsAreNotRendered() throws {
//            let scene = Scene()
//            var renderOrder: [String] = []
//
//            let hiddenParent = Node()
//            let visibleChild = MockDrawableNode(id: "child", zPosition: 1) { renderOrder.append($0) }
//            let visibleSibling = MockDrawableNode(id: "sibling", zPosition: 2) { renderOrder.append($0) }
//            
//            hiddenParent.isHidden = true
//            visibleChild.isHidden = false
//            visibleSibling.isHidden = false
//
//            scene.addChild(hiddenParent)
//            scene.addChild(visibleSibling)
//            hiddenParent.addChild(visibleChild)
//
//            let renderer = MockRenderer()
//            given(renderer).setDrawColor(.any).willReturn()
//            given(renderer).clear().willReturn()
//            given(renderer).present().willReturn()
//
//            scene.render(with: renderer)
//
//            #expect(renderOrder == ["sibling"]) // Only sibling should render, child is hidden by parent
//        }
//    }

//    @MainActor
//    @Suite(.mockSDL)
//    struct IgnoresSiblingOrderTests {
//        init() {
//            given(sdl).destroySurface(.any).willReturn()
//            given(sdl).destroyTexture(.any).willReturn()
//        }
//
//        func ignoresSiblingOrderHonorsZPositionButGroupsByTexture() throws {
//            let scene = Scene()
//            scene.ignoresSiblingOrder = true
//            var renderOrder: [String] = []
//
//            // Create different textures for grouping
//            let textureA = createMockTexture()
//            let textureB = createMockTexture()
//
//            // Add nodes with same z-position but different textures in mixed order
//            let nodeA1 = MockDrawableNode(id: "A1", zPosition: 1, texture: textureA) { renderOrder.append($0) }
//            let nodeB1 = MockDrawableNode(id: "B1", zPosition: 1, texture: textureB) { renderOrder.append($0) }
//            let nodeA2 = MockDrawableNode(id: "A2", zPosition: 1, texture: textureA) { renderOrder.append($0) }
//            let nodeB2 = MockDrawableNode(id: "B2", zPosition: 1, texture: textureB) { renderOrder.append($0) }
//
//            scene.addChild(nodeA1)
//            scene.addChild(nodeB1)
//            scene.addChild(nodeA2)
//            scene.addChild(nodeB2)
//
//            let renderer = MockRenderer()
//            given(renderer).setDrawColor(.any).willReturn()
//            given(renderer).clear().willReturn()
//            given(renderer).present().willReturn()
//
//            scene.render(with: renderer)
//
//            // Nodes should be grouped by texture (A nodes together, B nodes together)
//            // but within each group, sibling order is preserved
//            let aNodes = renderOrder.filter { $0.hasPrefix("A") }
//            let bNodes = renderOrder.filter { $0.hasPrefix("B") }
//
//            #expect(aNodes == ["A1", "A2"])
//            #expect(bNodes == ["B1", "B2"])
//            // Nodes with the same texture should be consecutive
//            let aConsecutive = renderOrder.firstIndex(of: "A2")! == renderOrder.firstIndex(of: "A1")! + 1
//            let bConsecutive = renderOrder.firstIndex(of: "B2")! == renderOrder.firstIndex(of: "B1")! + 1
//
//            #expect(aConsecutive && bConsecutive)
//        }
//
//        @Test
//        func ignoresSiblingOrderStillHonorsZPositionDifferences() throws {
//            let scene = Scene()
//            scene.ignoresSiblingOrder = true
//            var renderOrder: [String] = []
//
//            let textureA = createMockTexture()
//            let textureB = createMockTexture()
//
//            // Node with higher z-position but different texture
//            let lowZNodeA = MockDrawableNode(id: "lowA", zPosition: 1, texture: textureA) { renderOrder.append($0) }
//            let highZNodeB = MockDrawableNode(id: "highB", zPosition: 2, texture: textureB) { renderOrder.append($0) }
//            let lowZNodeB = MockDrawableNode(id: "lowB", zPosition: 1, texture: textureB) { renderOrder.append($0) }
//
//            scene.addChild(lowZNodeA)
//            scene.addChild(highZNodeB)
//            scene.addChild(lowZNodeB)
//
//            let renderer = MockRenderer()
//            given(renderer).setDrawColor(.any).willReturn()
//            given(renderer).clear().willReturn()
//            given(renderer).present().willReturn()
//
//            scene.render(with: renderer)
//
//            // Z-position must be honored: low z-position nodes before high z-position nodes
//            let lowZIndex = max(renderOrder.firstIndex(of: "lowA")!, renderOrder.firstIndex(of: "lowB")!)
//            let highZIndex = renderOrder.firstIndex(of: "highB")!
//
//            #expect(lowZIndex < highZIndex)
//        }
//
//        @Test
//        func ignoresSiblingOrderCanBeToggledDynamically() throws {
//            let scene = Scene()
//            var renderOrder: [String] = []
//
//            let textureA = createMockTexture()
//            let textureB = createMockTexture()
//
//            let nodeA = MockDrawableNode(id: "A", zPosition: 1, texture: textureA) { renderOrder.append($0) }
//            let nodeB = MockDrawableNode(id: "B", zPosition: 1, texture: textureB) { renderOrder.append($0) }
//
//            scene.addChild(nodeA)
//            scene.addChild(nodeB)
//
//            let renderer = MockRenderer()
//            given(renderer).setDrawColor(.any).willReturn()
//            given(renderer).clear().willReturn()
//            given(renderer).present().willReturn()
//
//            // First render with ignoresSiblingOrder = false
//            scene.ignoresSiblingOrder = false
//            scene.render(with: renderer)
//            let normalOrder = renderOrder
//
//            renderOrder.removeAll()
//
//            // Second render with ignoresSiblingOrder = true
//            scene.ignoresSiblingOrder = true
//            scene.render(with: renderer)
//            let optimizedOrder = renderOrder
//
//            // Both should contain the same nodes
//            #expect(Set(normalOrder) == Set(optimizedOrder))
//            #expect(normalOrder == ["A", "B"]) // Sibling order preserved when false
//        }
//
//        @Test
//        func ignoresSiblingOrderWithSameTexturePreservesSiblingOrder() throws {
//            let scene = Scene()
//            scene.ignoresSiblingOrder = true
//            var renderOrder: [String] = []
//
//            let sharedTexture = createMockTexture()
//
//            let node1 = MockDrawableNode(id: "first", zPosition: 1, texture: sharedTexture) { renderOrder.append($0) }
//            let node2 = MockDrawableNode(id: "second", zPosition: 1, texture: sharedTexture) { renderOrder.append($0) }
//            let node3 = MockDrawableNode(id: "third", zPosition: 1, texture: sharedTexture) { renderOrder.append($0) }
//
//            scene.addChild(node1)
//            scene.addChild(node2)
//            scene.addChild(node3)
//
//            let renderer = MockRenderer()
//            given(renderer).setDrawColor(.any).willReturn()
//            given(renderer).clear().willReturn()
//            given(renderer).present().willReturn()
//
//            scene.render(with: renderer)
//
//            // When using same texture, sibling order should be preserved
//            #expect(renderOrder == ["first", "second", "third"])
//        }
//
//        @Test
//        func ignoresSiblingOrderWorksWithHierarchies() throws {
//            let scene = Scene()
//            scene.ignoresSiblingOrder = true
//            var renderOrder: [String] = []
//
//            let textureA = createMockTexture()
//            let textureB = createMockTexture()
//
//            let parent = Node()
//            let childA = MockDrawableNode(id: "childA", zPosition: 1, texture: textureA) { renderOrder.append($0) }
//            let childB = MockDrawableNode(id: "childB", zPosition: 1, texture: textureB) { renderOrder.append($0) }
//            let rootA = MockDrawableNode(id: "rootA", zPosition: 1, texture: textureA) { renderOrder.append($0) }
//
//            scene.addChild(parent)
//            scene.addChild(rootA)
//            parent.addChild(childA)
//            parent.addChild(childB)
//
//            let renderer = MockRenderer()
//            given(renderer).setDrawColor(.any).willReturn()
//            given(renderer).clear().willReturn()
//            given(renderer).present().willReturn()
//
//            scene.render(with: renderer)
//
//            // Nodes with same texture should be grouped together regardless of hierarchy
//            let aNodes = renderOrder.filter { $0.hasSuffix("A") }
//            let bNodes = renderOrder.filter { $0.hasSuffix("B") }
//
//            #expect(aNodes.count == 2)
//            #expect(bNodes.count == 1)
//        }
//    }
}

//private class MockDrawableNode: Node, RenderableNode {
//    private let mockRenderComponent: MockRenderComponent
//    var anchorPoint: Point = .zero
//    let size: Size = Size(width: 10, height: 10)
//    var color: Color
//    private let id: String
//    
//    var renderComponents: [RenderComponent] {
//        return [mockRenderComponent]
//    }
//    
//    init(id: String, zPosition: Double, onRender: @escaping (String) -> Void) {
//        self.mockRenderComponent = MockRenderComponent(texture: nil, onRender: onRender, id: id)
//        self.id = id
//        self.color = .white
//        super.init()
//        self.zPosition = zPosition
//    }
//    
//    init(id: String, zPosition: Double, texture: Texture, onRender: @escaping (String) -> Void) {
//        self.mockRenderComponent = MockRenderComponent(texture: texture, onRender: onRender, id: id)
//        self.id = id
//        self.color = .white
//        super.init()
//        self.zPosition = zPosition
//    }
//}
