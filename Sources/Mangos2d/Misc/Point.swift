import SDL

/// A 2d point structure.
public struct Point: Equatable, Sendable {
    /// The point at the coordinate system's origin.
    public static let zero = Point(x: 0, y: 0)

    /// The point's x-coordinate value.
    public var x: Double

    /// The pooint's y-coordinate value.
    public var y: Double

    /// Creates a point.
    @inline(__always)
    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    @inline(__always)
    public static prefix func - (point: Point) -> Point {
        return Point(x: -point.x, y: -point.y)
    }

    @inline(__always)
    public static func + (left: Point, right: Point) -> Point {
        return Point(x: left.x + right.x, y: left.y + right.y)
    }
    
    @inline(__always)
    public static func += (left: inout Point, right: Point) {
        left = left + right
    }

    @inline(__always)
    public static func - (left: Point, right: Point) -> Point {
        return Point(x: left.x - right.x, y: left.y - right.y)
    }
    
    @inline(__always)
    public static func -= (left: inout Point, right: Point) {
        left = left - right
    }

    @inline(__always)
    public static func * (left: Point, right: Double) -> Point {
       return Point(x: left.x * right, y: left.y * right)
    }
    
    @inline(__always)
    public static func *= (left: inout Point, right: Double) {
        left = left * right
    }

    @inline(__always)
    public static func / (left: Point, right: Double) -> Point {
        return Point(x: left.x / right, y: left.y / right)
    }
    
    @inline(__always)
    public static func /= (left: inout Point, right: Double) {
        left = left / right
    }

    /// The distance between this point and another.
    @inline(__always)
    public func distance(to other: Point) -> Double {
        let dx = other.x - x
        let dy = other.y - y
        return (dx * dx + dy * dy).squareRoot()
    }
}

internal extension Point {
    @inline(__always)
    var sdlPoint: SDL_FPoint {
        return SDL_FPoint(x: Float(x), y: Float(y))
    }
}

extension Point: Decodable {
    private enum CodingKeys: CodingKey {
        case x, y
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            x: try values.decode(Double.self, forKey: .x),
            y: try values.decode(Double.self, forKey: .y)
        )
    }
}
