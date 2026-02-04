import SDL

open class Scene: Node {
    /// The color to clear the screen to before rendering the scene nodes.
    public var backgroundColor: Color = .black

    public override init() {
        super.init()
        userInteractionEnabled = true
    }

    /// Calculates the local transform for the scene, including the display scale to convert from points to pixels.
    override internal func calculateLocalTransform() -> Matrix {
        let totalScale = scale * Director.shared.displayScale
        return Matrix(translation: position, rotation: zRotation, scale: totalScale)
    }
}
