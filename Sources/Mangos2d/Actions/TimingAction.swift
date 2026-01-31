import Foundation

private struct TimingActionContext: ActionContext {
    var childContext: any ActionContext
    var elapsedTime: TimeInterval
    var previousEasedProgress: Double
}

private struct TimingAction: TypedAction {
    typealias ContextType = TimingActionContext

    let x1: Double
    let y1: Double
    let x2: Double
    let y2: Double
    let action: Action

    func start(with node: Node) -> TimingActionContext {
        return TimingActionContext(
            childContext: action.start(with: node),
            elapsedTime: 0,
            previousEasedProgress: 0
        )
    }

    func update(node: Node, context: inout TimingActionContext, deltaTime: TimeInterval) {
        context.elapsedTime += deltaTime

        let linearProgress = action.duration > 0
            ? min(context.elapsedTime / action.duration, 1.0)
            : 1.0

        let easedProgress = cubicBezier(t: linearProgress)
        let easedDelta = (easedProgress - context.previousEasedProgress) * action.duration

        action.update(node, context: &context.childContext, deltaTime: easedDelta)
        context.previousEasedProgress = easedProgress
    }

    /// Evaluates the cubic bezier curve at parameter t to find the y value.
    /// Since timing curves map x (time) to y (progress), we need to:
    /// 1. Find the bezier parameter that gives us x = t
    /// 2. Return the y value at that parameter
    private func cubicBezier(t x: Double) -> Double {
        // For x = 0 or x = 1, return exact values
        if x <= 0 { return 0 }
        if x >= 1 { return 1 }

        // Find the bezier parameter that produces x using Newton-Raphson
        var t = x // Initial guess
        for _ in 0..<8 {
            let currentX = bezierX(t)
            let derivative = bezierXDerivative(t)

            if abs(derivative) < 1e-6 {
                break
            }

            let newT = t - (currentX - x) / derivative
            if abs(newT - t) < 1e-6 {
                t = newT
                break
            }
            t = newT
        }

        // Clamp t to valid range
        t = max(0, min(1, t))

        return bezierY(t)
    }

    /// X component of the cubic bezier: Bx(t) = 3(1-t)²t·x1 + 3(1-t)t²·x2 + t³
    private func bezierX(_ t: Double) -> Double {
        let mt = 1 - t
        return 3 * mt * mt * t * x1 + 3 * mt * t * t * x2 + t * t * t
    }

    /// Derivative of X component: Bx'(t)
    private func bezierXDerivative(_ t: Double) -> Double {
        let mt = 1 - t
        return 3 * mt * mt * x1 + 6 * mt * t * (x2 - x1) + 3 * t * t * (1 - x2)
    }

    /// Y component of the cubic bezier: By(t) = 3(1-t)²t·y1 + 3(1-t)t²·y2 + t³
    private func bezierY(_ t: Double) -> Double {
        let mt = 1 - t
        return 3 * mt * mt * t * y1 + 3 * mt * t * t * y2 + t * t * t
    }
}

extension Action {
    /// Creates an action that applies a cubic bezier timing function to a child action.
    /// - Parameters:
    ///   - x1: X coordinate of the first control point (0-1).
    ///   - y1: Y coordinate of the first control point.
    ///   - x2: X coordinate of the second control point (0-1).
    ///   - y2: Y coordinate of the second control point.
    ///   - action: The child action to apply timing to.
    /// - Returns: An action with the bezier timing curve applied.
    public static func cubicBezier(x1: Double, y1: Double, x2: Double, y2: Double, action: Action) -> Action {
        return Action(
            TimingAction(x1: x1, y1: y1, x2: x2, y2: y2, action: action),
            duration: action.duration
        )
    }

    /// Creates an action with the standard "ease" timing function.
    /// Control points: (0.25, 0.1, 0.25, 1)
    /// - Parameter action: The child action to apply timing to.
    /// - Returns: An action with ease timing applied.
    public static func ease(_ action: Action) -> Action {
        return cubicBezier(x1: 0.25, y1: 0.1, x2: 0.25, y2: 1, action: action)
    }

    /// Creates an action with the standard "ease-in" timing function.
    /// Control points: (0.42, 0, 1, 1)
    /// - Parameter action: The child action to apply timing to.
    /// - Returns: An action with ease-in timing applied.
    public static func easeIn(_ action: Action) -> Action {
        return cubicBezier(x1: 0.42, y1: 0, x2: 1, y2: 1, action: action)
    }

    /// Creates an action with the standard "ease-out" timing function.
    /// Control points: (0, 0, 0.58, 1)
    /// - Parameter action: The child action to apply timing to.
    /// - Returns: An action with ease-out timing applied.
    public static func easeOut(_ action: Action) -> Action {
        return cubicBezier(x1: 0, y1: 0, x2: 0.58, y2: 1, action: action)
    }

    /// Creates an action with the standard "ease-in-out" timing function.
    /// Control points: (0.42, 0, 0.58, 1)
    /// - Parameter action: The child action to apply timing to.
    /// - Returns: An action with ease-in-out timing applied.
    public static func easeInOut(_ action: Action) -> Action {
        return cubicBezier(x1: 0.42, y1: 0, x2: 0.58, y2: 1, action: action)
    }
}
