/// A 2d size structure.
public struct Size: Equatable, Sendable {
    /// A size with both a width and height of 0.
    public static let zero = Size(width: 0, height: 0)

    /// The size's width.
    public var width: Double

    /// The size's height.
    public var height: Double

    /// Creates a size.
    @inline(__always)
    public init(width: Double, height: Double) {
        self.width = width
        self.height = height
    }

    @inline(__always)
    public static func * (left: Size, right: Double) -> Size {
       return Size(width: left.width * right, height: left.height * right)
    }
    
    @inline(__always)
    public static func *= (left: inout Size, right: Double) {
        left = left * right
    }

    @inline(__always)
    public static func / (left: Size, right: Double) -> Size {
       return Size(width: left.width / right, height: left.height / right)
    }
    
    @inline(__always)
    public static func /= (left: inout Size, right: Double) {
        left = left / right
    }
}

extension Size: Decodable {
    private enum CodingKeys: String, CodingKey {
        case width, height, w, h
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            width: try values.decodeIfPresent(Double.self, forKey: .width)
                ?? values.decode(Double.self, forKey: .w),
            height: try values.decodeIfPresent(Double.self, forKey: .height)
                ?? values.decode(Double.self, forKey: .h)
        )
    }
}
