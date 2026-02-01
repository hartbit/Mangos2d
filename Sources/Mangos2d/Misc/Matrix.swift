import Foundation

/// A 3x3 matrix used to store affine transformations.
public struct Matrix: Equatable, Sendable {
    public static let identity = Matrix(m00: 1, m01: 0, m02: 0, m10: 0, m11: 1, m12: 0, m20: 0, m21: 0, m22: 1)

    public var m00: Double
    public var m01: Double
    public var m02: Double
    public var m10: Double
    public var m11: Double
    public var m12: Double
    public var m20: Double
    public var m21: Double
    public var m22: Double

    @inline(__always)
    public init(m00: Double, m01: Double, m02: Double, m10: Double, m11: Double, m12: Double, m20: Double, m21: Double, m22: Double) {
        self.m00 = m00
        self.m01 = m01
        self.m02 = m02
        self.m10 = m10
        self.m11 = m11
        self.m12 = m12
        self.m20 = m20
        self.m21 = m21
        self.m22 = m22
    }

    /// Creates a matrix representing an affine transformation of a translation, a rotation, and a scale.
    /// - Parameters:
    ///     - translation: The translation of the transform.
    ///     - rotation: The rotation of the transform (in radians).
    ///     - scale: The scale of the transform.
    ///
    /// ```
    /// translation      rotation           scale
    /// ⎡1 0 t_x⎤   ⎡cos(r) -sin(r) 0⎤   ⎡s_x   0 0⎤
    /// ⎢0 1 t_y⎥ × ⎢sin(r)  cos(r) 0⎥ × ⎢  0 s_y 0⎥
    /// ⎣0 0   1⎦   ⎣     0       0 1⎦   ⎣  0   0 1⎦
    /// ```
    ///
    @inline(__always)
    public init(translation: Point, rotation: Double, scale: Scale) {
        // Rotation is negated because we are in a right-handed coordinate system (y-axis points down).
        let cos = cos(-rotation)
        let sin = sin(-rotation)
        m00 = cos * scale.x
        m01 = sin * scale.x
        m02 = 0
        m10 = -sin * scale.y
        m11 = cos * scale.y
        m12 = 0
        m20 = translation.x
        m21 = translation.y
        m22 = 1
    }

    @inline(__always)
    public static func * (lhs: Matrix, rhs: Matrix) -> Matrix {
        return Matrix(
            m00: lhs.m00 * rhs.m00 + lhs.m10 * rhs.m01 + lhs.m20 * rhs.m02,
            m01: lhs.m01 * rhs.m00 + lhs.m11 * rhs.m01 + lhs.m21 * rhs.m02,
            m02: lhs.m02 * rhs.m00 + lhs.m12 * rhs.m01 + lhs.m22 * rhs.m02,
            m10: lhs.m00 * rhs.m10 + lhs.m10 * rhs.m11 + lhs.m20 * rhs.m12,
            m11: lhs.m01 * rhs.m10 + lhs.m11 * rhs.m11 + lhs.m21 * rhs.m12,
            m12: lhs.m02 * rhs.m10 + lhs.m12 * rhs.m11 + lhs.m22 * rhs.m12,
            m20: lhs.m00 * rhs.m20 + lhs.m10 * rhs.m21 + lhs.m20 * rhs.m22,
            m21: lhs.m01 * rhs.m20 + lhs.m11 * rhs.m21 + lhs.m21 * rhs.m22,
            m22: lhs.m02 * rhs.m20 + lhs.m12 * rhs.m21 + lhs.m22 * rhs.m22,
        )
    }

    @inline(__always)
    public static func * (lhs: Matrix, rhs: Point) -> Point {
        return Point(
            x: lhs.m00 * rhs.x + lhs.m10 * rhs.y + lhs.m20,
            y: lhs.m01 * rhs.x + lhs.m11 * rhs.y + lhs.m21
        )
    }

    @inline(__always)
    internal static func * (lhs: Matrix, rhs: Rect) -> Quad {
        return Quad(
            topLeft: lhs * rhs.topLeft,
            topRight: lhs * rhs.topRight,
            bottomLeft: lhs * rhs.bottomLeft
        )
    }

    @inline(__always)
    internal static func * (lhs: Matrix, rhs: Quad) -> Quad {
        return Quad(
            topLeft: lhs * rhs.topLeft,
            topRight: lhs * rhs.topRight,
            bottomLeft: lhs * rhs.bottomLeft
        )
    }

    /// Returns the inverse of this matrix.
    /// - Note: For affine transformation matrices, this computes the inverse transformation.
    @inline(__always)
    public var inverse: Matrix {
        // For a 3x3 affine matrix where the last row is [0, 0, 1]:
        // ⎡a b tx⎤
        // ⎢c d ty⎥
        // ⎣0 0  1⎦
        // The inverse is:
        // ⎡ d/det -b/det (-d*tx + b*ty)/det⎤
        // ⎢-c/det  a/det ( c*tx - a*ty)/det⎥
        // ⎣     0      0                  1⎦
        let det = m00 * m11 - m01 * m10
        guard det != 0 else { return .identity }

        let invDet = 1.0 / det
        return Matrix(
            m00: m11 * invDet,
            m01: -m01 * invDet,
            m02: 0,
            m10: -m10 * invDet,
            m11: m00 * invDet,
            m12: 0,
            m20: (m10 * m21 - m11 * m20) * invDet,
            m21: (m01 * m20 - m00 * m21) * invDet,
            m22: 1
        )
    }
}
