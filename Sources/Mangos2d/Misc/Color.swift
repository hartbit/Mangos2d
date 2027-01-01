import SDL

/// Represents a color with red, green, blue, and alpha components.
public struct Color: Equatable, Sendable {
    /// Black color with an alpha of 1.
    public static let black = Color(red: 0, green: 0, blue: 0, alpha: 1)

    /// White color with an alpha of 1.
    public static let white = Color(red: 1, green: 1, blue: 1, alpha: 1)

    /// The red component of the color in the range 0-1.
    public let red: Double

    /// The green component of the color in the range 0-1.
    public let green: Double

    /// The blue component of the color in the range 0-1.
    public let blue: Double

    /// The alpha component of the color in the range 0-1.
    public let alpha: Double

    internal var sdlColor: SDL_Color {
        // Components outside of 0-1 are valid when drawing on the GPU, but don't fit in a byte.
        func byte(_ component: Double) -> UInt8 {
            // Unlike `min` and `max`, these also replace NaN.
            return UInt8(Double.minimum(.maximum(component, 0), 1) * 255)
        }
        return SDL_Color(r: byte(red), g: byte(green), b: byte(blue), a: byte(alpha))
    }

    internal var sdlFColor: SDL_FColor {
        return SDL_FColor(r: Float(red), g: Float(green), b: Float(blue), a: Float(alpha))
    }

    /// Creates a color from its components.
    @inline(__always)
    public init(red: Double, green: Double, blue: Double, alpha: Double) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }
}
