import Testing
import Mockable
@testable import Mangos2d

@Suite(.mockingSDL)
@MainActor
struct AnimateActionTests {
    private let frames: [SpriteFrame]
    private let sprite: SpriteNode

    init() {
        given(mockSDL).destroySurface(.any).willReturn()
        let texture = createMockTexture()
        frames = (0..<3).map {
            SpriteFrame(
                texture: texture,
                frame: Rect(x: Double($0), y: 0, width: 1, height: 1),
                rotated: false,
                offset: .zero,
                originalSize: Size(width: 1, height: 1)
            )
        }
        sprite = SpriteNode(texture: texture)
    }

    @Test(arguments: [(-0.5, 0.0), (0.5, 0.0), (1.5, 1.0), (10, 2.0)])
    func showsTheFrameAtTheElapsedTime(time: Double, expectedX: Double) {
        sprite.run(.animate(with: frames, timePerFrame: 1))
        sprite.update(deltaTime: time)

        #expect(sprite.spriteFrame?.frame.x == expectedX)
    }

    @Test
    func acceptsNegativeTimeWithInstantFrames() {
        sprite.run(.animate(with: frames, timePerFrame: 0))
        sprite.update(deltaTime: -0.5)

        #expect(sprite.spriteFrame?.frame.x == 0)
    }
}
