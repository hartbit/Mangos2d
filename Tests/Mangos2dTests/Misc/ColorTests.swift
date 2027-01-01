import Testing
@testable import Mangos2d

struct ColorTests {
    @Test
    func convertsToBytes() {
        let color = Color(red: 0, green: 0.5, blue: 1, alpha: 1).sdlColor

        #expect((color.r, color.g, color.b, color.a) == (0, 127, 255, 255))
    }

    @Test
    func clampsComponentsThatDoNotFitInAByte() {
        let color = Color(red: -1, green: 1.5, blue: .nan, alpha: .infinity).sdlColor

        #expect((color.r, color.g, color.b, color.a) == (0, 255, 0, 255))
    }
}
