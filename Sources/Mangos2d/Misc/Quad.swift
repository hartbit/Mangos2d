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

    /// Returns the axis-aligned bounding rectangle that contains all four corners of the quad.
    var boundingRect: Rect {
        let br = bottomRight
        let minX = min(topLeft.x, topRight.x, bottomLeft.x, br.x)
        let minY = min(topLeft.y, topRight.y, bottomLeft.y, br.y)
        let maxX = max(topLeft.x, topRight.x, bottomLeft.x, br.x)
        let maxY = max(topLeft.y, topRight.y, bottomLeft.y, br.y)
        return Rect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
}
