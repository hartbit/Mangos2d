import Mangos2d

final class StartScene: Scene {
//    let sprite: SpriteNode
//    var isReducingAlpha = true

    override init() {
//        SpriteFrameCache.shared.addSpriteFrames(fromSheetAtPath: "Assets/Pack1-Low.json")
//        sprite = SpriteNode(spriteFrame: .named("PackInterfaceTop"))
//        let winSize = Director.shared.windowSizeInPixels
//        sprite.anchorPoint = Point(x: 0, y: 0)
//        sprite.setScale(winSize.width / sprite.size.width)
//        sprite.position = .zero
        super.init()
        backgroundColor = .white

        let winSize = Director.shared.windowSizeInPixels

        let font = TTFFontCache.shared.addFont(atPath: "Assets/ChopinScript.otf")
        font.size = 100
        font.style = [.underlined]
        let labelNode = LabelNode(ttfFont: font)
        labelNode.text = "Mangos2d is the best 2d engine ever!"
        labelNode.wrapWidth = 800
        labelNode.horizontalAlignment = .center
        labelNode.color = Color(red: 0, green: 0, blue: 1, alpha: 1)
        labelNode.position = Point(x: winSize.width / 2, y: winSize.height / 2)
//        labelNode.anchorPoint = .zero
        addChild(labelNode)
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
