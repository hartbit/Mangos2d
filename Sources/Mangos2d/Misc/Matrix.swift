import Foundation

/// A 3x3 matrix used to store affine transformations.
internal struct Matrix: Equatable, Sendable {
    static let identity = Matrix(m00: 1, m01: 0, m02: 0, m10: 0, m11: 1, m12: 0, m20: 0, m21: 0, m22: 1)

    var m00: Double
    var m01: Double
    var m02: Double
    var m10: Double
    var m11: Double
    var m12: Double
    var m20: Double
    var m21: Double
    var m22: Double

    @inline(__always)
    init(m00: Double, m01: Double, m02: Double, m10: Double, m11: Double, m12: Double, m20: Double, m21: Double, m22: Double) {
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

    /// Creates a matrix representing an affine transform:
    /// ⎡cos(r)×s_x  -sin(r)×s_y  t_x⎤
    /// ⎢sin(r)×s_x   cos(r)×s_y  t_y⎥
    /// ⎣         0            0    1⎦
    /// - Parameters:
    ///     - translation: The translation of the transform.
    ///     - rotation: The rotation of the transform (in radians).
    ///     - scale: The scale of the transform.
    @inline(__always) init(translation: Point, rotation: Double, scale: Scale) {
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
    static func * (lhs: Matrix, rhs: Matrix) -> Matrix {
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
    static func * (lhs: Matrix, rhs: Point) -> Point {
        return Point(
            x: lhs.m00 * rhs.x + lhs.m10 * rhs.y + lhs.m20,
            y: lhs.m01 * rhs.x + lhs.m11 * rhs.y + lhs.m21
        )
    }
}
