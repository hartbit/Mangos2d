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
