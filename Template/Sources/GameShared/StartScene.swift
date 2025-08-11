import Mangos2d

final class StartScene: Scene {
    let sprite: SpriteNode
    var isReducingAlpha = true
    let atlas: TextureAtlas

    override init() {
        atlas = TextureCache.shared.addTexturesFromAtlas(atPath: "Assets/Pack1-Low.json")
        sprite = SpriteNode(imagePath: "PackInterfaceTop")
//        let winSize = Director.shared.windowSizeInPixels
        sprite.anchorPoint = Point(x: 0, y: 0)
        sprite.position = Point(
            x: 0,
            y: 0
        )
        sprite.setScale(4)
        super.init()
        backgroundColor = .white
        addChild(sprite)
    }

//    override func update(deltaTime: Double) {
//        if isReducingAlpha {
//            sprite.alpha -= deltaTime * 0.5
//            if sprite.alpha < 0 {
//                isReducingAlpha = false
//            }
//        } else {
//            sprite.alpha += deltaTime * 0.5
//            if sprite.alpha > 1 {
//                isReducingAlpha = true
//            }
//        }
//    }
}
