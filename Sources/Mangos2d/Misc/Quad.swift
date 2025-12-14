internal struct Quad: Equatable, Sendable {
    static let zero = Quad(topLeft: .zero, topRight: .zero, bottomLeft: .zero)

    let topLeft: Point
    let topRight: Point
    let bottomLeft: Point

    var bottomRight: Point {
        return Point(
            x: topRight.x + bottomLeft.x - topLeft.x,
            y: topRight.y + bottomLeft.y - topLeft.y
        )
    }
}
