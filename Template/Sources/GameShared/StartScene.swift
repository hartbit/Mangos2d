import Mangos2d

final class StartScene: Scene {
    let labelNode: LabelNode
//    var isReducingAlpha = true

    override init() {
        let winSize = Director.shared.windowSizeInPixels

        let rectNode = RectNode(size: Size(width: 400, height: 400))
        rectNode.position = Point(x: winSize.width / 2, y: winSize.height / 2)
//        rectNode.anchorPoint = .zero
        rectNode.color = Color(red: 1, green: 0, blue: 0, alpha: 1)

//        let font = try! TTFFontCache.shared.addFont(atPath: "Assets/PublicPixel.ttf")
//        font.size = 100
//        font.style = [.underlined]
//        let labelNode = LabelNode(ttfFont: font)
//        labelNode.anchorPoint = .zero
        // These files ship with the game, so failing to load them is a bug.
        try! AudioEngine.shared.playBackgroundMusic(at: "Assets/Theme.mp3", looping: true)
        try! AudioEngine.shared.playEffect(at: "Assets/MenuButtonBack.wav")

        labelNode = try! LabelNode(bmFontAtPath: "Assets/FontNormal-hd.fnt")
        labelNode.text = "Here is a longish prose area made as a calm parade of ideas and forms.\nIt uses letters and space only and aims to be clear and serene."
        labelNode.wrapWidth = 400
        labelNode.horizontalAlignment = .center
        labelNode.position = Point(x: winSize.width / 2, y: winSize.height / 2)
//        labelNode.anchorPoint = .zero
//        try! SpriteFrameCache.shared.addSpriteFrames(fromSheetAtPath: "Assets/Sprites.json")
//        sprite = SpriteNode(spriteFrame: .named("Coin"))
//        let winSize = Director.shared.windowSizeInPixels
//        sprite.anchorPoint = Point(x: 0, y: 0)
//        sprite.setScale(winSize.width / sprite.size.width)
//        sprite.position = .zero
        super.init()
        backgroundColor = .white
        addChild(rectNode)
        addChild(labelNode)
    }

    override func update(deltaTime: Double) {
        labelNode.zRotation += deltaTime
    }
}
