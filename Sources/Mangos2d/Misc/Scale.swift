/// A 2d scale factor.
public struct Scale: Equatable, Sendable {
    /// The identity scale factor (1, 1).
    public static let identity = Scale(x: 1, y: 1)

    /// The x-coordinate scale factor.
    public let x: Double

    /// The y-coordinate scale factor.
    public let y: Double

    /// Creates a scale.
    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    @inline(__always)
    public static func * (left: Scale, right: Double) -> Scale {
       return Scale(x: left.x * right, y: left.y * right)
    }
}
