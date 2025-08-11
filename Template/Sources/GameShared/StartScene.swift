import Mangos2d

final class StartScene: Scene {
    let sprite: SpriteNode
    var isReducingAlpha = true

    override init() {
        sprite = SpriteNode(imagePath: "Assets/Logo.png")
        let winSize = Director.shared.windowSizeInPixels
        sprite.position = Point(
            x: winSize.width / 2,
            y: winSize.height / 2
        )
        sprite.color = Color(red: 1, green: 0, blue: 0, alpha: 1)
        super.init()
        addChild(sprite)
    }

    override func update(deltaTime: Double) {
        if isReducingAlpha {
            sprite.alpha -= deltaTime * 0.5
            if sprite.alpha < 0 {
                isReducingAlpha = false
            }
        } else {
            sprite.alpha += deltaTime * 0.5
            if sprite.alpha > 1 {
                isReducingAlpha = true
            }
        }
    }
}
