import Testing
import Mockable
@testable import Mangos2d

@MainActor
@Suite(.mockingSDL)
struct RenderQueueTests {
    @MainActor
    class RenderOrder {
        let renderQueue = RenderQueue()
        let mockRenderer = MockRenderer()
        let textureA = createMockTexture()
        let textureB = createMockTexture()
        var renderOrder: [String] = []

        init() {
            let sdlTexture = createMockSDLTexture()
            given(mockRenderer).createTexture(from: .any).willReturn(sdlTexture)
            given(mockRenderer).setTextureColor(.any, color: .any).willReturn()
            given(mockRenderer).setTextureAlpha(.any, alpha: .any).willReturn()
            given(mockRenderer).renderTexture(.any, sourceRect: .any, targetTopLeft: .any, targetTopRight: .any, targetBottomLeft: .any).willReturn()

            given(mockSDL).destroySurface(.any).willReturn()
            given(mockSDL).destroyTexture(.any).willReturn()

            #if DEBUG
            renderQueue.debugRenderCallback = { [unowned self] node, component in
                let nodeId = (node as! TestRenderableNode).id
                let textureId = component.texture === textureA ? "a" : "b"
                renderOrder.append("\(nodeId)_\(textureId)")
            }
            #endif
        }

        @Test func ignoresSiblingOrderFalse() async throws {
            renderQueue.ignoresSiblingOrder = false

            let parent = Node()

            let backNode1 = TestRenderableNode(id: "back1", textures: [textureB, textureA, textureB], zPosition: 1)
            let backNode2 = TestRenderableNode(id: "back2", textures: [textureA], zPosition: 1)
            let frontNode1 = TestRenderableNode(id: "front1", textures: [textureA], zPosition: 10)
            let frontNode2 = TestRenderableNode(id: "front2", textures: [textureA], zPosition: 10)

            parent.addChild(backNode1)
            parent.addChild(frontNode1)
            parent.addChild(backNode2)
            parent.addChild(frontNode2)

            renderQueue.addNode(frontNode1)
            renderQueue.addNode(backNode2)
            renderQueue.addNode(backNode1)
            renderQueue.addNode(frontNode2)

            renderQueue.render(with: mockRenderer)

            #if DEBUG
            // Expected order: z-position first, then DFS order, then texture within same node.
            #expect(
                renderOrder == ["back1_a", "back1_b", "back1_b", "back2_a", "front1_a", "front2_a"] ||
                renderOrder == ["back1_b", "back1_b", "back1_a", "back2_a", "front1_a", "front2_a"]
            )
            #endif

            verify(mockRenderer).renderTexture(.any, sourceRect: .any, targetTopLeft: .any, targetTopRight: .any, targetBottomLeft: .any).called(6)
        }

        @Test func ignoresSiblingOrderTrue() async throws {
            renderQueue.ignoresSiblingOrder = true

            let parent = Node()

            let backNode1 = TestRenderableNode(id: "back1", textures: [textureB, textureA, textureB], zPosition: 1)
            let backNode2 = TestRenderableNode(id: "back2", textures: [textureA], zPosition: 1)
            let frontNode1 = TestRenderableNode(id: "front1", textures: [textureA], zPosition: 10)
            let frontNode2 = TestRenderableNode(id: "front2", textures: [textureA], zPosition: 10)

            parent.addChild(backNode1)
            parent.addChild(frontNode1)
            parent.addChild(backNode2)
            parent.addChild(frontNode2)

            renderQueue.addNode(frontNode1)
            renderQueue.addNode(backNode2)
            renderQueue.addNode(backNode1)
            renderQueue.addNode(frontNode2)

            renderQueue.render(with: mockRenderer)

            #if DEBUG
            // Expected order: z-position first, then texture, then DFS order.
            #expect(
                renderOrder == ["back1_a", "back2_a", "back1_b", "back1_b", "front1_a", "front2_a"] ||
                renderOrder == ["back1_b", "back1_b", "back1_a", "back2_a", "front1_a", "front2_a"]
            )
            #endif

            verify(mockRenderer).renderTexture(.any, sourceRect: .any, targetTopLeft: .any, targetTopRight: .any, targetBottomLeft: .any).called(6)
        }

        @Test func onZPositionChanged() async throws {
            renderQueue.ignoresSiblingOrder = false

            let parent = Node()

            let node1 = TestRenderableNode(id: "node1", texture: textureA, zPosition: 1)
            let node2 = TestRenderableNode(id: "node2", texture: textureA, zPosition: 2)
            let node3 = TestRenderableNode(id: "node3", texture: textureA, zPosition: 3)

            parent.addChild(node1)
            parent.addChild(node2)
            parent.addChild(node3)

            renderQueue.addNode(node1)
            renderQueue.addNode(node2)
            renderQueue.addNode(node3)

            renderQueue.render(with: mockRenderer)
            renderOrder = []

            // Change node3's z-position to be lower than node1
            node3.zPosition = 0
            renderQueue.onZPositionChanged(node3)

            renderQueue.render(with: mockRenderer)

            #if DEBUG
            // Expected order: node3 (z=0), node1 (z=1), node2 (z=2)
            #expect(renderOrder == ["node3_a", "node1_a", "node2_a"])
            #endif

            verify(mockRenderer).renderTexture(.any, sourceRect: .any, targetTopLeft: .any, targetTopRight: .any, targetBottomLeft: .any).called(6)
        }

        @Test func onComponentTextureChanged() async throws {
            renderQueue.ignoresSiblingOrder = true

            let parent = Node()

            let node1 = TestRenderableNode(id: "node1", texture: textureB, zPosition: 1)
            let node2 = TestRenderableNode(id: "node2", texture: textureB, zPosition: 1)
            let node3 = TestRenderableNode(id: "node3", texture: textureA, zPosition: 1)

            parent.addChild(node1)
            parent.addChild(node2)
            parent.addChild(node3)

            renderQueue.addNode(node1)
            renderQueue.addNode(node2)
            renderQueue.addNode(node3)

            renderQueue.render(with: mockRenderer)
            renderOrder = []

            // Change node1's texture from textureB to textureA
            // This should move node1 to be rendered before node2 (since textureA < textureB)
            node1.renderComponents[0].texture = textureA
            renderQueue.onComponentTextureChanged(node1)

            renderQueue.render(with: mockRenderer)

            #if DEBUG
            // Expected order: when ignoresSiblingOrder=true, sort by z-position, then texture, then DFS
            // All have z=1, so sort by texture: textureA (node1, node3), then textureB (node2)
            // Within same texture, sort by DFS: node1 before node3
            #expect(
                renderOrder == ["node1_a", "node3_a", "node2_b"] ||
                renderOrder == ["node2_b", "node1_a", "node3_a"]
            )
            #endif

            verify(mockRenderer).renderTexture(.any, sourceRect: .any, targetTopLeft: .any, targetTopRight: .any, targetBottomLeft: .any).called(6)
        }

        @Test func onComponentsChanged() async throws {
            renderQueue.ignoresSiblingOrder = false

            let parent = Node()

            let node1 = TestRenderableNode(id: "node1", texture: textureA, zPosition: 1)
            let node2 = TestRenderableNode(id: "node2", texture: textureA, zPosition: 1)

            parent.addChild(node1)
            parent.addChild(node2)

            renderQueue.addNode(node1)
            renderQueue.addNode(node2)

            renderQueue.render(with: mockRenderer)
            renderOrder = []

            // Change node1's components from 1 component to 3 components
            node1.renderComponents = [
                RenderComponent(texture: textureA),
                RenderComponent(texture: textureB),
                RenderComponent(texture: textureA)
            ]
            renderQueue.onComponentsChanged(node1)

            renderQueue.render(with: mockRenderer)

            #if DEBUG
            // Expected order: node1's 3 components (sorted by texture: a, a, b), then node2
            #expect(
                renderOrder == ["node1_a", "node1_a", "node1_b", "node2_a"] ||
                renderOrder == ["node1_b", "node1_a", "node1_a", "node2_a"]
            )
            #endif

            verify(mockRenderer).renderTexture(.any, sourceRect: .any, targetTopLeft: .any, targetTopRight: .any, targetBottomLeft: .any).called(6)
        }
    }
}

class TestRenderableNode: Node, RenderableNode {
    let id: String
    var renderComponents: [RenderComponent]
    var color: Color = .white
    var anchorPoint: Point = Point(x: 0.5, y: 0.5)

    var size: Size {
        return renderComponents.first?.size ?? .zero
    }

    init(id: String, texture: Texture, zPosition: Double = 0) {
        self.id = id
        self.renderComponents = [RenderComponent(texture: texture)]
        super.init()
        self.zPosition = zPosition
    }

    init(id: String, textures: [Texture], zPosition: Double = 0) {
        self.id = id
        self.renderComponents = textures.map { RenderComponent(texture: $0) }
        super.init()
        self.zPosition = zPosition
    }
}
