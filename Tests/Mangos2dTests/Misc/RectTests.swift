import Testing
@testable import Mangos2d

struct RectTests {
    @MainActor
    struct UnionTests {
        @Test func unionOfTwoNonOverlappingRects() {
            let rect1 = Rect(x: 0, y: 0, width: 10, height: 10)
            let rect2 = Rect(x: 20, y: 20, width: 10, height: 10)

            let result = rect1.formUnion(rect2)

            #expect(result.x == 0)
            #expect(result.y == 0)
            #expect(result.width == 30)
            #expect(result.height == 30)
        }

        @Test func unionOfOverlappingRects() {
            let rect1 = Rect(x: 0, y: 0, width: 20, height: 20)
            let rect2 = Rect(x: 10, y: 10, width: 20, height: 20)

            let result = rect1.formUnion(rect2)

            #expect(result.x == 0)
            #expect(result.y == 0)
            #expect(result.width == 30)
            #expect(result.height == 30)
        }

        @Test func unionOfContainedRect() {
            let outer = Rect(x: 0, y: 0, width: 100, height: 100)
            let inner = Rect(x: 25, y: 25, width: 50, height: 50)

            let result = outer.formUnion(inner)

            #expect(result.x == 0)
            #expect(result.y == 0)
            #expect(result.width == 100)
            #expect(result.height == 100)
        }

        @Test func unionWithZeroSizeRectContainsItsOrigin() {
            // A zero-size rect participates as a point, so the union expands
            // to contain its origin.
            let rect = Rect(x: 10, y: 20, width: 30, height: 40)
            let zeroRect = Rect(x: 0, y: 0, width: 0, height: 0)

            let result1 = rect.formUnion(zeroRect)
            let result2 = zeroRect.formUnion(rect)

            #expect(result1 == Rect(x: 0, y: 0, width: 40, height: 60))
            #expect(result2 == Rect(x: 0, y: 0, width: 40, height: 60))
        }

        @Test func unionOfTwoZeroSizeRectsSpansTheirOrigins() {
            let zero1 = Rect(x: 5, y: 10, width: 0, height: 0)
            let zero2 = Rect(x: 20, y: 30, width: 0, height: 0)

            let result = zero1.formUnion(zero2)

            #expect(result == Rect(x: 5, y: 10, width: 15, height: 20))
        }

        @Test func unionWithNegativeOrigin() {
            let rect1 = Rect(x: -10, y: -10, width: 20, height: 20)
            let rect2 = Rect(x: 5, y: 5, width: 10, height: 10)

            let result = rect1.formUnion(rect2)

            #expect(result.x == -10)
            #expect(result.y == -10)
            #expect(result.width == 25)
            #expect(result.height == 25)
        }

        @Test func unionIsCommutative() {
            let rect1 = Rect(x: 0, y: 0, width: 10, height: 10)
            let rect2 = Rect(x: 5, y: 5, width: 20, height: 20)

            let result1 = rect1.formUnion(rect2)
            let result2 = rect2.formUnion(rect1)

            #expect(result1 == result2)
        }
    }

    @MainActor
    struct IntersectionTests {
        @Test func intersectionOfOverlappingRects() {
            let rect1 = Rect(x: 0, y: 0, width: 20, height: 20)
            let rect2 = Rect(x: 10, y: 10, width: 20, height: 20)

            #expect(rect1.formIntersection(rect2) == Rect(x: 10, y: 10, width: 10, height: 10))
        }

        @Test func intersectionOfNonOverlappingRectsIsNil() {
            let rect1 = Rect(x: 0, y: 0, width: 10, height: 10)
            let rect2 = Rect(x: 20, y: 20, width: 10, height: 10)

            #expect(rect1.formIntersection(rect2) == nil)
        }

        @Test func intersectionSeparatedOnASingleAxisIsNil() {
            let rect = Rect(x: 0, y: 0, width: 10, height: 10)
            // Overlaps in x but not in y, and vice versa.
            let below = Rect(x: 5, y: 20, width: 10, height: 10)
            let beside = Rect(x: 20, y: 5, width: 10, height: 10)

            #expect(rect.formIntersection(below) == nil)
            #expect(rect.formIntersection(beside) == nil)
        }

        @Test func intersectionOfContainedRectIsTheInnerRect() {
            let outer = Rect(x: 0, y: 0, width: 100, height: 100)
            let inner = Rect(x: 25, y: 25, width: 50, height: 50)

            #expect(outer.formIntersection(inner) == inner)
            #expect(inner.formIntersection(outer) == inner)
        }

        @Test func intersectionOfIdenticalRectsIsTheSameRect() {
            let rect = Rect(x: 10, y: 20, width: 30, height: 40)

            #expect(rect.formIntersection(rect) == rect)
        }

        @Test func intersectionOfTouchingRectsIsDegenerateNotNil() {
            let rect = Rect(x: 0, y: 0, width: 10, height: 10)
            // Sharing an edge yields a zero-width rect; sharing only a corner
            // yields a zero-size rect. Neither is nil.
            let edgeTouching = Rect(x: 10, y: 0, width: 10, height: 10)
            let cornerTouching = Rect(x: 10, y: 10, width: 10, height: 10)

            #expect(rect.formIntersection(edgeTouching) == Rect(x: 10, y: 0, width: 0, height: 10))
            #expect(rect.formIntersection(cornerTouching) == Rect(x: 10, y: 10, width: 0, height: 0))
        }

        @Test func intersectionWithNegativeOrigin() {
            let rect1 = Rect(x: -10, y: -10, width: 20, height: 20)
            let rect2 = Rect(x: -5, y: -5, width: 20, height: 20)

            #expect(rect1.formIntersection(rect2) == Rect(x: -5, y: -5, width: 15, height: 15))
        }

        @Test func intersectionIsCommutative() {
            let rect1 = Rect(x: 0, y: 0, width: 15, height: 15)
            let rect2 = Rect(x: 5, y: 5, width: 20, height: 20)

            #expect(rect1.formIntersection(rect2) == rect2.formIntersection(rect1))
        }
    }

    @MainActor
    struct TranslatedTests {
        @Test func translatedMovesTheOrigin() {
            let rect = Rect(x: 10, y: 20, width: 30, height: 40)

            #expect(rect.translated(by: Point(x: 5, y: -10)) == Rect(x: 15, y: 10, width: 30, height: 40))
        }

        @Test func translatedByZeroIsUnchanged() {
            let rect = Rect(x: 10, y: 20, width: 30, height: 40)

            #expect(rect.translated(by: .zero) == rect)
        }
    }

    @MainActor
    struct EdgeTests {
        @Test func edgesAtOrigin() {
            let rect = Rect(x: 10, y: 20, width: 100, height: 200)

            #expect(rect.left == 10)
            #expect(rect.right == 110)
            #expect(rect.top == 20)
            #expect(rect.bottom == 220)
        }

        @Test func edgesWithNegativeOrigin() {
            let rect = Rect(x: -30, y: -40, width: 60, height: 80)

            #expect(rect.left == -30)
            #expect(rect.right == 30)
            #expect(rect.top == -40)
            #expect(rect.bottom == 40)
        }

        @Test func edgesWithZeroSize() {
            let rect = Rect(x: 5, y: 10, width: 0, height: 0)

            #expect(rect.left == 5)
            #expect(rect.right == 5)
            #expect(rect.top == 10)
            #expect(rect.bottom == 10)
        }
    }

    @MainActor
    struct ContainsTests {
        @Test func containsPointInside() {
            let rect = Rect(x: 0, y: 0, width: 100, height: 100)

            #expect(rect.contains(Point(x: 50, y: 50)))
        }

        @Test func containsPointOnEdges() {
            let rect = Rect(x: 0, y: 0, width: 100, height: 100)

            #expect(rect.contains(Point(x: 0, y: 0)))       // Origin (inclusive)
            #expect(!rect.contains(Point(x: 100, y: 0)))    // Right edge (exclusive)
            #expect(!rect.contains(Point(x: 0, y: 100)))    // Bottom edge (exclusive)
            #expect(!rect.contains(Point(x: 100, y: 100)))  // Bottom-right corner (exclusive)
            #expect(rect.contains(Point(x: 99, y: 0)))      // Just inside right edge
            #expect(rect.contains(Point(x: 0, y: 99)))      // Just inside bottom edge
        }

        @Test func doesNotContainPointOutside() {
            let rect = Rect(x: 10, y: 10, width: 50, height: 50)

            #expect(!rect.contains(Point(x: 0, y: 0)))     // Below and left
            #expect(!rect.contains(Point(x: 100, y: 100))) // Above and right
            #expect(!rect.contains(Point(x: 5, y: 35)))    // Left of rect
            #expect(!rect.contains(Point(x: 35, y: 5)))    // Below rect
        }

        @Test func containsWithNegativeOrigin() {
            let rect = Rect(x: -50, y: -50, width: 100, height: 100)

            #expect(rect.contains(Point(x: 0, y: 0)))
            #expect(rect.contains(Point(x: -50, y: -50)))
            #expect(!rect.contains(Point(x: 50, y: 50)))   // Upper bound exclusive
            #expect(rect.contains(Point(x: 49, y: 49)))    // Just inside upper bound
            #expect(!rect.contains(Point(x: -51, y: 0)))
            #expect(!rect.contains(Point(x: 51, y: 0)))
        }

        @Test func zeroSizeRectContainsNothing() {
            let rect = Rect(x: 25, y: 25, width: 0, height: 0)

            #expect(!rect.contains(Point(x: 25, y: 25)))
            #expect(!rect.contains(Point(x: 26, y: 25)))
            #expect(!rect.contains(Point(x: 25, y: 26)))
        }
    }

    @MainActor
    struct NaNTests {
        @Test func unionAcceptsNaN() {
            let invalid = Rect(x: .nan, y: .nan, width: 10, height: 10)
            let valid = Rect(x: 0, y: 0, width: 10, height: 10)

            // The result is meaningless, but computing it must not crash.
            _ = invalid.formUnion(valid)
            _ = valid.formUnion(invalid)
        }
    }
}
