import Mangos2d

final class StartScene: Scene {
    let sprite: SpriteNode

    override init() {
        sprite = SpriteNode(imagePath: "Assets/Logo.png")
        let winSize = Director.shared.windowSizeInPixels
        sprite.position = Point(
            x: winSize.width / 2,
            y: winSize.height / 2
        )
        super.init()
        addChild(sprite)
    }

    override func update(deltaTime: Double) {
        sprite.zRotation += .pi * deltaTime
    }
}
