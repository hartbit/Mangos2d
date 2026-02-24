import SDL

/// A rectangular region.
public struct Rect: Equatable, Sendable {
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


    /// Returns the smallest rectangle that contains both this rectangle and the specified rectangle.
    /// - Parameter other: The other rectangle to union with.
    /// - Returns: The union of both rectangles.
    func union(_ other: Rect) -> Rect {
        // Handle empty rectangles (zero size)
        if size.width == 0 && size.height == 0 {
            return other
        }
        if other.size.width == 0 && other.size.height == 0 {
            return self
        }

        let minX = min(origin.x, other.origin.x)
        let minY = min(origin.y, other.origin.y)
        let maxX = max(origin.x + size.width, other.origin.x + other.size.width)
        let maxY = max(origin.y + size.height, other.origin.y + other.size.height)

        return Rect(
            origin: Point(x: minX, y: minY),
            size: Size(width: maxX - minX, height: maxY - minY)
        )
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
