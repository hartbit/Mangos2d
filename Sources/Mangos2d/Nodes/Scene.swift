import SDL

open class Scene: Node {
    /// The color to clear the screen to before rendering the scene nodes.
    public var backgroundColor: Color = .black

    public override init() {
        super.init()
        isUserInteractionEnabled = true
    }
}
