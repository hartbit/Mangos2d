import Testing
@testable import Mangos2d
import Foundation

struct MatrixTests {
    @Test
    func identityMatrixIsCorrect() {
        let identity = Matrix.identity
        
        #expect(identity.m00.isApproximatelyEqual(to: 1))
        #expect(identity.m01.isApproximatelyEqual(to: 0))
        #expect(identity.m02.isApproximatelyEqual(to: 0))
        #expect(identity.m10.isApproximatelyEqual(to: 0))
        #expect(identity.m11.isApproximatelyEqual(to: 1))
        #expect(identity.m12.isApproximatelyEqual(to: 0))
        #expect(identity.m20.isApproximatelyEqual(to: 0))
        #expect(identity.m21.isApproximatelyEqual(to: 0))
        #expect(identity.m22.isApproximatelyEqual(to: 1))
    }
    
    @Test
    func customInitializerSetsAllValues() {
        let matrix = Matrix(
            m00: 1.0, m01: 2.0, m02: 3.0,
            m10: 4.0, m11: 5.0, m12: 6.0,
            m20: 7.0, m21: 8.0, m22: 9.0
        )
        
        #expect(matrix.m00.isApproximatelyEqual(to: 1.0))
        #expect(matrix.m01.isApproximatelyEqual(to: 2.0))
        #expect(matrix.m02.isApproximatelyEqual(to: 3.0))
        #expect(matrix.m10.isApproximatelyEqual(to: 4.0))
        #expect(matrix.m11.isApproximatelyEqual(to: 5.0))
        #expect(matrix.m12.isApproximatelyEqual(to: 6.0))
        #expect(matrix.m20.isApproximatelyEqual(to: 7.0))
        #expect(matrix.m21.isApproximatelyEqual(to: 8.0))
        #expect(matrix.m22.isApproximatelyEqual(to: 9.0))
    }
    
    struct AffineTransformTests {
        @Test
        func identityTransform() {
            let matrix = Matrix(
                translation: Point.zero,
                rotation: 0.0,
                scale: Scale.identity
            )
            
            #expect(matrix.m00.isApproximatelyEqual(to: 1.0))
            #expect(matrix.m01.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m02.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m10.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m11.isApproximatelyEqual(to: 1.0))
            #expect(matrix.m12.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m20.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m21.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m22.isApproximatelyEqual(to: 1.0))
        }
        
        @Test
        func translationOnly() {
            let matrix = Matrix(
                translation: Point(x: 10.0, y: 20.0),
                rotation: 0.0,
                scale: Scale.identity
            )
            
            #expect(matrix.m00.isApproximatelyEqual(to: 1.0))
            #expect(matrix.m01.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m02.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m10.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m11.isApproximatelyEqual(to: 1.0))
            #expect(matrix.m12.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m20.isApproximatelyEqual(to: 10.0))
            #expect(matrix.m21.isApproximatelyEqual(to: 20.0))
            #expect(matrix.m22.isApproximatelyEqual(to: 1.0))
        }
        
        @Test
        func scaleOnly() {
            let matrix = Matrix(
                translation: Point.zero,
                rotation: 0.0,
                scale: Scale(x: 2.0, y: 3.0)
            )
            
            #expect(matrix.m00.isApproximatelyEqual(to: 2.0))
            #expect(matrix.m01.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m02.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m10.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m11.isApproximatelyEqual(to: 3.0))
            #expect(matrix.m12.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m20.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m21.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m22.isApproximatelyEqual(to: 1.0))
        }
        
        @Test
        func rotation90Degrees() {
            let matrix = Matrix(
                translation: Point.zero,
                rotation: .pi / 2,
                scale: Scale.identity
            )
            
            #expect(matrix.m00.isApproximatelyEqual(to: 0.0, absoluteTolerance: 1e-15))
            #expect(matrix.m01.isApproximatelyEqual(to: -1.0))
            #expect(matrix.m02.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m10.isApproximatelyEqual(to: 1.0))
            #expect(matrix.m11.isApproximatelyEqual(to: 0.0, absoluteTolerance: 1e-15))
            #expect(matrix.m12.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m20.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m21.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m22.isApproximatelyEqual(to: 1.0))
        }
        
        @Test
        func rotation180Degrees() {
            let matrix = Matrix(
                translation: Point.zero,
                rotation: .pi,
                scale: Scale.identity
            )
            
            #expect(matrix.m00.isApproximatelyEqual(to: -1.0))
            #expect(matrix.m01.isApproximatelyEqual(to: 0.0, absoluteTolerance: 1e-15))
            #expect(matrix.m02.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m10.isApproximatelyEqual(to: 0.0, absoluteTolerance: 1e-15))
            #expect(matrix.m11.isApproximatelyEqual(to: -1.0))
            #expect(matrix.m12.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m20.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m21.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m22.isApproximatelyEqual(to: 1.0))
        }

        @Test
        func combinedTransform() {
            let matrix = Matrix(
                translation: Point(x: 5.0, y: 10.0),
                rotation: .pi / 4,
                scale: Scale(x: 2.0, y: 3.0)
            )
            
            #expect(matrix.m00.isApproximatelyEqual(to: 1.4142135623730951))
            #expect(matrix.m01.isApproximatelyEqual(to: -1.414213562373095))
            #expect(matrix.m02.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m10.isApproximatelyEqual(to: 2.1213203435596424))
            #expect(matrix.m11.isApproximatelyEqual(to: 2.121320343559643))
            #expect(matrix.m12.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m20.isApproximatelyEqual(to: 5.0))
            #expect(matrix.m21.isApproximatelyEqual(to: 10.0))
            #expect(matrix.m22.isApproximatelyEqual(to: 1.0))
        }
    }
    
    struct MatrixMultiplicationTests {
        @Test
        func identityMultiplication() {
            let matrix = Matrix(
                m00: 1.0, m01: 2.0, m02: 3.0,
                m10: 4.0, m11: 5.0, m12: 6.0,
                m20: 7.0, m21: 8.0, m22: 9.0
            )
            
            let result = matrix * Matrix.identity
            
            #expect(result == matrix)
        }
        
        @Test
        func multiplicationWithIdentity() {
            let matrix = Matrix(
                m00: 1.0, m01: 2.0, m02: 3.0,
                m10: 4.0, m11: 5.0, m12: 6.0,
                m20: 7.0, m21: 8.0, m22: 9.0
            )
            
            let result = Matrix.identity * matrix
            
            #expect(result == matrix)
        }
        
        @Test
        func basicMatrixMultiplication() {
            let a = Matrix(
                m00: 1.0, m01: 2.0, m02: 3.0,
                m10: 4.0, m11: 5.0, m12: 6.0,
                m20: 7.0, m21: 8.0, m22: 9.0
            )
            
            let b = Matrix(
                m00: 9.0, m01: 8.0, m02: 7.0,
                m10: 6.0, m11: 5.0, m12: 4.0,
                m20: 3.0, m21: 2.0, m22: 1.0
            )
            
            let result = a * b
            
            // Based on the implementation's column-major multiplication:
            // result.m00 = a.m00*b.m00 + a.m10*b.m01 + a.m20*b.m02 = 1*9 + 4*8 + 7*7 = 90
            // result.m01 = a.m01*b.m00 + a.m11*b.m01 + a.m21*b.m02 = 2*9 + 5*8 + 8*7 = 114
            // result.m02 = a.m02*b.m00 + a.m12*b.m01 + a.m22*b.m02 = 3*9 + 6*8 + 9*7 = 138
            // result.m10 = a.m00*b.m10 + a.m10*b.m11 + a.m20*b.m12 = 1*6 + 4*5 + 7*4 = 54
            // result.m11 = a.m01*b.m10 + a.m11*b.m11 + a.m21*b.m12 = 2*6 + 5*5 + 8*4 = 69
            // result.m12 = a.m02*b.m10 + a.m12*b.m11 + a.m22*b.m12 = 3*6 + 6*5 + 9*4 = 84
            // result.m20 = a.m00*b.m20 + a.m10*b.m21 + a.m20*b.m22 = 1*3 + 4*2 + 7*1 = 18
            // result.m21 = a.m01*b.m20 + a.m11*b.m21 + a.m21*b.m22 = 2*3 + 5*2 + 8*1 = 24
            // result.m22 = a.m02*b.m20 + a.m12*b.m21 + a.m22*b.m22 = 3*3 + 6*2 + 9*1 = 30
            #expect(result.m00.isApproximatelyEqual(to: 90.0))
            #expect(result.m01.isApproximatelyEqual(to: 114.0))
            #expect(result.m02.isApproximatelyEqual(to: 138.0))
            #expect(result.m10.isApproximatelyEqual(to: 54.0))
            #expect(result.m11.isApproximatelyEqual(to: 69.0))
            #expect(result.m12.isApproximatelyEqual(to: 84.0))
            #expect(result.m20.isApproximatelyEqual(to: 18.0))
            #expect(result.m21.isApproximatelyEqual(to: 24.0))
            #expect(result.m22.isApproximatelyEqual(to: 30.0))
        }
    }
    
    struct PointTransformationTests {
        @Test
        func identityTransformPoint() {
            let point = Point(x: 5.0, y: 10.0)
            let result = Matrix.identity * point
            
            #expect(result.x.isApproximatelyEqual(to: 5.0))
            #expect(result.y.isApproximatelyEqual(to: 10.0))
        }
        
        @Test
        func translatePoint() {
            let matrix = Matrix(
                translation: Point(x: 10.0, y: 20.0),
                rotation: 0.0,
                scale: Scale.identity
            )
            
            let point = Point(x: 5.0, y: 8.0)
            let result = matrix * point
            
            #expect(result.x.isApproximatelyEqual(to: 15.0))
            #expect(result.y.isApproximatelyEqual(to: 28.0))
        }
        
        @Test
        func scalePoint() {
            let matrix = Matrix(
                translation: Point.zero,
                rotation: 0.0,
                scale: Scale(x: 2.0, y: 3.0)
            )
            
            let point = Point(x: 4.0, y: 6.0)
            let result = matrix * point
            
            #expect(result.x.isApproximatelyEqual(to: 8.0))
            #expect(result.y.isApproximatelyEqual(to: 18.0))
        }
        
        @Test
        func rotatePoint90Degrees() {
            let matrix = Matrix(
                translation: Point.zero,
                rotation: .pi / 2,
                scale: Scale.identity
            )
            
            let point = Point(x: 1.0, y: 0.0)
            let result = matrix * point
            
            #expect(result.x.isApproximatelyEqual(to: 0.0, absoluteTolerance: 1e-15))
            #expect(result.y.isApproximatelyEqual(to: -1.0))
        }
        
        @Test
        func complexPointTransformation() {
            let matrix = Matrix(
                translation: Point(x: 10.0, y: 20.0),
                rotation: .pi / 4,
                scale: Scale(x: 2.0, y: 1.0)
            )
            
            let point = Point(x: 1.0, y: 1.0)
            let result = matrix * point
            
            let sqrt2over2 = sqrt(2.0) / 2.0
            let expectedX = 10.0 + sqrt2over2 * 2.0 + sqrt2over2 * 1.0
            let expectedY = 20.0 - sqrt2over2 * 2.0 + sqrt2over2 * 1.0
            
            #expect(result.x.isApproximatelyEqual(to: expectedX))
            #expect(result.y.isApproximatelyEqual(to: expectedY))
        }
        
        @Test
        func transformOrigin() {
            let matrix = Matrix(
                translation: Point(x: 5.0, y: 10.0),
                rotation: .pi / 2,
                scale: Scale(x: 2.0, y: 3.0)
            )
            
            let result = matrix * Point.zero
            
            #expect(result.x.isApproximatelyEqual(to: 5.0))
            #expect(result.y.isApproximatelyEqual(to: 10.0))
        }
    }
    
    struct EqualityTests {
        @Test
        func identicalMatricesAreEqual() {
            let matrix1 = Matrix(
                m00: 1.0, m01: 2.0, m02: 3.0,
                m10: 4.0, m11: 5.0, m12: 6.0,
                m20: 7.0, m21: 8.0, m22: 9.0
            )
            
            let matrix2 = Matrix(
                m00: 1.0, m01: 2.0, m02: 3.0,
                m10: 4.0, m11: 5.0, m12: 6.0,
                m20: 7.0, m21: 8.0, m22: 9.0
            )
            
            #expect(matrix1 == matrix2)
        }
        
        @Test
        func differentMatricesAreNotEqual() {
            let matrix1 = Matrix(
                m00: 1.0, m01: 2.0, m02: 3.0,
                m10: 4.0, m11: 5.0, m12: 6.0,
                m20: 7.0, m21: 8.0, m22: 9.0
            )
            
            let matrix2 = Matrix(
                m00: 1.1, m01: 2.0, m02: 3.0,
                m10: 4.0, m11: 5.0, m12: 6.0,
                m20: 7.0, m21: 8.0, m22: 9.0
            )
            
            #expect(matrix1 != matrix2)
        }
        
        @Test
        func identityMatricesAreEqual() {
            #expect(Matrix.identity == Matrix.identity)
        }
    }

    struct InverseTests {
        @Test
        func identityInverseIsIdentity() {
            let inverse = Matrix.identity.inverse

            #expect(inverse.m00.isApproximatelyEqual(to: 1))
            #expect(inverse.m01.isApproximatelyEqual(to: 0))
            #expect(inverse.m02.isApproximatelyEqual(to: 0))
            #expect(inverse.m10.isApproximatelyEqual(to: 0))
            #expect(inverse.m11.isApproximatelyEqual(to: 1))
            #expect(inverse.m12.isApproximatelyEqual(to: 0))
            #expect(inverse.m20.isApproximatelyEqual(to: 0))
            #expect(inverse.m21.isApproximatelyEqual(to: 0))
            #expect(inverse.m22.isApproximatelyEqual(to: 1))
        }

        @Test
        func inverseOfTranslation() {
            let matrix = Matrix(
                translation: Point(x: 10.0, y: 20.0),
                rotation: 0.0,
                scale: Scale.identity
            )

            let inverse = matrix.inverse

            // Inverse should translate by (-10, -20)
            #expect(inverse.m00.isApproximatelyEqual(to: 1))
            #expect(inverse.m01.isApproximatelyEqual(to: 0))
            #expect(inverse.m10.isApproximatelyEqual(to: 0))
            #expect(inverse.m11.isApproximatelyEqual(to: 1))
            #expect(inverse.m20.isApproximatelyEqual(to: -10))
            #expect(inverse.m21.isApproximatelyEqual(to: -20))
        }

        @Test
        func inverseOfScale() {
            let matrix = Matrix(
                translation: Point.zero,
                rotation: 0.0,
                scale: Scale(x: 2.0, y: 4.0)
            )

            let inverse = matrix.inverse

            // Inverse should scale by (0.5, 0.25)
            #expect(inverse.m00.isApproximatelyEqual(to: 0.5))
            #expect(inverse.m11.isApproximatelyEqual(to: 0.25))
        }

        @Test
        func inverseOfRotation90Degrees() {
            let matrix = Matrix(
                translation: Point.zero,
                rotation: .pi / 2,
                scale: Scale.identity
            )

            let inverse = matrix.inverse

            // Inverse of 90° rotation is -90° rotation
            #expect(inverse.m00.isApproximatelyEqual(to: 0, absoluteTolerance: 1e-15))
            #expect(inverse.m01.isApproximatelyEqual(to: 1))
            #expect(inverse.m10.isApproximatelyEqual(to: -1))
            #expect(inverse.m11.isApproximatelyEqual(to: 0, absoluteTolerance: 1e-15))
        }

        @Test
        func matrixTimesInverseIsIdentity() {
            let matrix = Matrix(
                translation: Point(x: 15.0, y: 25.0),
                rotation: .pi / 3,
                scale: Scale(x: 2.0, y: 1.5)
            )

            let result = matrix * matrix.inverse

            #expect(result.m00.isApproximatelyEqual(to: 1))
            #expect(result.m01.isApproximatelyEqual(to: 0, absoluteTolerance: 1e-14))
            #expect(result.m02.isApproximatelyEqual(to: 0))
            #expect(result.m10.isApproximatelyEqual(to: 0, absoluteTolerance: 1e-14))
            #expect(result.m11.isApproximatelyEqual(to: 1))
            #expect(result.m12.isApproximatelyEqual(to: 0))
            #expect(result.m20.isApproximatelyEqual(to: 0, absoluteTolerance: 1e-13))
            #expect(result.m21.isApproximatelyEqual(to: 0, absoluteTolerance: 1e-13))
            #expect(result.m22.isApproximatelyEqual(to: 1))
        }

        @Test
        func inverseTimesMatrixIsIdentity() {
            let matrix = Matrix(
                translation: Point(x: 5.0, y: -10.0),
                rotation: .pi / 6,
                scale: Scale(x: 3.0, y: 2.0)
            )

            let result = matrix.inverse * matrix

            #expect(result.m00.isApproximatelyEqual(to: 1))
            #expect(result.m01.isApproximatelyEqual(to: 0, absoluteTolerance: 1e-14))
            #expect(result.m02.isApproximatelyEqual(to: 0))
            #expect(result.m10.isApproximatelyEqual(to: 0, absoluteTolerance: 1e-14))
            #expect(result.m11.isApproximatelyEqual(to: 1))
            #expect(result.m12.isApproximatelyEqual(to: 0))
            #expect(result.m20.isApproximatelyEqual(to: 0, absoluteTolerance: 1e-13))
            #expect(result.m21.isApproximatelyEqual(to: 0, absoluteTolerance: 1e-13))
            #expect(result.m22.isApproximatelyEqual(to: 1))
        }

        @Test
        func inverseUndoesPointTransformation() {
            let matrix = Matrix(
                translation: Point(x: 100.0, y: 200.0),
                rotation: .pi / 4,
                scale: Scale(x: 2.0, y: 3.0)
            )

            let originalPoint = Point(x: 5.0, y: 10.0)
            let transformed = matrix * originalPoint
            let restored = matrix.inverse * transformed

            #expect(restored.x.isApproximatelyEqual(to: originalPoint.x, absoluteTolerance: 1e-13))
            #expect(restored.y.isApproximatelyEqual(to: originalPoint.y, absoluteTolerance: 1e-13))
        }

        @Test
        func singularMatrixReturnsIdentity() {
            // Create a singular matrix (determinant = 0)
            let singular = Matrix(
                m00: 1, m01: 2, m02: 0,
                m10: 2, m11: 4, m12: 0,  // Row is multiple of first row -> det = 0
                m20: 0, m21: 0, m22: 1
            )

            let inverse = singular.inverse

            #expect(inverse == Matrix.identity)
        }
    }
}
