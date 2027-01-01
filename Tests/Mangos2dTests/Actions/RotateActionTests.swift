import Testing
import Numerics
@testable import Mangos2d

@MainActor
struct RotateActionTests {
    /// The angles are in turns, and converted to radians.
    @Test(arguments: [(0.0, 0.25, 0.25), (0.4, -0.4, 0.6), (0.0, 4.25, 0.25), (-4.0, 0.25, -3.75)])
    func rotatesByTheShortestPath(from start: Double, to target: Double, expected: Double) {
        let node = Node()
        node.zRotation = start * 2 * .pi
        node.run(.rotateTo(target * 2 * .pi, duration: 1))
        node.update(deltaTime: 1)

        #expect(node.zRotation.isApproximatelyEqual(to: expected * 2 * .pi, absoluteTolerance: 1e-9))
    }

    @Test(.timeLimit(.minutes(1)))
    func acceptsHugeAngles() {
        let node = Node()
        node.run(.rotateTo(1e300, duration: 1))
        node.update(deltaTime: 1)

        #expect(abs(node.zRotation) <= .pi)
    }

    // Exit tests aren't available on Android.
    #if !os(Android)
    @Test(arguments: [Double.nan, .infinity])
    func crashesOnInvalidAngles(angle: Double) async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) { @MainActor [angle = angle as Double] in
            _ = Action.rotateTo(angle, duration: 1)
        }
        expectMessage("Can't rotate to an angle of \(angle)", in: result)
    }
    #endif
}
