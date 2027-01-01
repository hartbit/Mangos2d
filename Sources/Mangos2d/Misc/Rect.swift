import SDL

/// A rectangular region.
public struct Rect: Equatable, Sendable {
    /// The rect at the coordinate system's origin and with zero size.
    public static let zero = Rect(origin: .zero, size: .zero)

    /// The rect's origin.
    public var origin: Point

    /// The rect's size.
    public var size: Size

    /// Creates a rectangle.
    @inline(__always)
    public init(origin: Point, size: Size) {
        self.origin = origin
        self.size = size
    }

    /// Creates a rectangle.
    @inline(__always)
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.origin = Point(x: x, y: y)
        self.size = Size(width: width, height: height)
    }

    /// Creates a rectangle.
    @inline(__always)
    public init(left: Double, right: Double, top: Double, bottom: Double) {
        precondition(right >= left)
        precondition(bottom >= top)
        self.origin = Point(x: left, y: top)
        self.size = Size(width: right - left, height: bottom - top)
    }
}

public extension Rect {
    /// The x-coordinate of the rectangle's origin.
    @inline(__always)
    var x: Double {
        return origin.x
    }

    /// The y-coordinate of the rectangle's origin.
    @inline(__always)
    var y: Double {
        return origin.y
    }

    /// The rectangle's width.
    @inline(__always)
    var width: Double {
        return size.width
    }

    /// The rectangle's height.
    @inline(__always)
    var height: Double {
        return size.height
    }

    /// The bottom-left point of the rectangle.
    @inline(__always)
    var left: Double {
        return origin.x
    }

    /// The bottom-left point of the rectangle.
    @inline(__always)
    var right: Double {
        return origin.x + size.width
    }

    /// The bottom-left point of the rectangle.
    @inline(__always)
    var top: Double {
        return origin.y
    }

    /// The bottom-left point of the rectangle.
    @inline(__always)
    var bottom: Double {
        return origin.y + size.height
    }

    /// The top-left point of the rectangle (same as origin).
    @inline(__always)
    var topLeft: Point {
        return origin
    }

    /// The top-right point of the rectangle.
    @inline(__always)
    var topRight: Point {
        return Point(x: origin.x + size.width, y: origin.y)
    }

    /// The bottom-left point of the rectangle.
    @inline(__always)
    var bottomLeft: Point {
        return Point(x: origin.x, y: origin.y + size.height)
    }

    /// The bottom-right point of the rectangle.
    @inline(__always)
    var bottomRight: Point {
        return Point(x: origin.x + size.width, y: origin.y + size.height)
    }

    /// Returns whether the rectangle contains a specified point.
    /// - Parameter point: The point to test.
    func contains(_ point: Point) -> Bool {
        return point.x >= origin.x
            && point.x < origin.x + size.width
            && point.y >= origin.y
            && point.y < origin.y + size.height
    }

    /// Returns the rectangle with its origin translated by the specified offset.
    /// - Parameter offset: The offset to translate the origin by.
    func translated(by offset: Point) -> Rect {
        return Rect(origin: origin + offset, size: size)
    }

    /// Translates the rectangle origin by the specified offset.
    /// - Parameter offset: The offset to translate the origin by.
    mutating func translate(by offset: Point) {
        origin += offset
    }
    
    /// Returns the rectangle with its origin and size scaled by the specified factor.
    /// - Parameter scale: The factor to scale the rect by.
    func scaled(by factor: Double) -> Rect {
        return Rect(origin: origin * factor, size: size * factor)
    }

    /// Scales the rectangle origin anf size by the specified factor.
    /// - Parameter offset: The factor to scale the rect by.
    mutating func scale(by factor: Double) {
        origin *= factor
        size = size * factor
    }

    /// Returns the smallest rectangle that contains both this rectangle and the specified rectangle.
    /// - Parameter other: The other rectangle to union with.
    /// - Returns: The union of both rectangles.
    func formUnion(_ other: Rect) -> Rect {
        let left = min(left, other.left)
        let right = max(right, other.right)
        let top = min(top, other.top)
        let bottom = max(bottom, other.bottom)
        // Don't use the initializer that checks its values: it would crash on NaN.
        return Rect(x: left, y: top, width: right - left, height: bottom - top)
    }

    /// Returns the largest rectangle that is completely contained in both this rectangle and the specified rectangle.
    /// - Parameter other: The other rectangle to intersect with.
    /// - Returns: The intersection of both rectangles or null if they don't intersect.
    func formIntersection(_ other: Rect) -> Rect? {
        let left = max(left, other.left)
        let right = min(right, other.right)
        let top = max(top, other.top)
        let bottom = min(bottom, other.bottom)
        guard left <= right && top <= bottom else { return nil }
        return Rect(left: left, right: right, top: top, bottom: bottom)
    }
}

internal extension Rect {
    @inline(__always)
    var sdlRect: SDL_FRect {
        SDL_FRect(x: Float(origin.x), y: Float(origin.y), w: Float(size.width), h: Float(size.height))
    }

    var quad: Quad {
        Quad(topLeft: topLeft, topRight: topRight, bottomLeft: bottomLeft)
    }
}

extension Rect: Decodable {
    private enum CodingKeys: String, CodingKey {
        case x, y, width, height, w, h
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            x: try values.decode(Double.self, forKey: .x),
            y: try values.decode(Double.self, forKey: .y),
            width: try values.decodeIfPresent(Double.self, forKey: .width)
                ?? values.decode(Double.self, forKey: .w),
            height: try values.decodeIfPresent(Double.self, forKey: .height)
                ?? values.decode(Double.self, forKey: .h)
        )
    }
}
