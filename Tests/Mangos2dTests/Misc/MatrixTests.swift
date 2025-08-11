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
                scale: Scale.identity,
                offset: .zero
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
                scale: Scale.identity,
                offset: .zero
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
                scale: Scale(x: 2.0, y: 3.0),
                offset: .zero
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
                scale: Scale.identity,
                offset: .zero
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
                scale: Scale.identity,
                offset: .zero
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
        func offsetOnly() {
            let matrix = Matrix(
                translation: Point.zero,
                rotation: 0.0,
                scale: .identity,
                offset: Point(x: 5, y: 10)
            )

            #expect(matrix.m00.isApproximatelyEqual(to: 1.0))
            #expect(matrix.m01.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m02.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m10.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m11.isApproximatelyEqual(to: 1.0))
            #expect(matrix.m12.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m20.isApproximatelyEqual(to: -5.0))
            #expect(matrix.m21.isApproximatelyEqual(to: -10.0))
            #expect(matrix.m22.isApproximatelyEqual(to: 1.0))
        }

        @Test
        func combinedTransform() {
            let matrix = Matrix(
                translation: Point(x: 5.0, y: 10.0),
                rotation: .pi / 4,
                scale: Scale(x: 2.0, y: 3.0),
                offset: Point(x: 5, y: 10)
            )
            
            #expect(matrix.m00.isApproximatelyEqual(to: 1.4142135623730951))
            #expect(matrix.m01.isApproximatelyEqual(to: -1.414213562373095))
            #expect(matrix.m02.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m10.isApproximatelyEqual(to: 2.1213203435596424))
            #expect(matrix.m11.isApproximatelyEqual(to: 2.121320343559643))
            #expect(matrix.m12.isApproximatelyEqual(to: 0.0))
            #expect(matrix.m20.isApproximatelyEqual(to: -23.2842712474619))
            #expect(matrix.m21.isApproximatelyEqual(to: -4.142135623730951))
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
                scale: Scale.identity,
                offset: .zero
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
                scale: Scale(x: 2.0, y: 3.0),
                offset: .zero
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
                scale: Scale.identity,
                offset: .zero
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
                scale: Scale(x: 2.0, y: 1.0),
                offset: .zero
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
                scale: Scale(x: 2.0, y: 3.0),
                offset: .zero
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
}
