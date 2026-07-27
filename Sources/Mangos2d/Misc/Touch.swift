import Foundation
import SDL

/// Represents a single touch event from a finger on the screen.
///
/// A `Touch` object encapsulates information about a touch, including its unique identifier,
/// timestamp, pressure, and location. Touch objects are created by the system when the user
/// touches the screen and are passed to `Responder` nodes through touch event methods.
///
/// ## Topics
///
/// ### Identifying the Touch
/// - ``id``
/// - ``timestamp``
///
/// ### Touch Properties
/// - ``force``
///
/// ### Getting Touch Location
/// - ``location(in:)``
/// - ``previousLocation(in:)``
@MainActor
public struct Touch: @MainActor Hashable {
    private let event: SDL_TouchFingerEvent

    /// Creates a touch from an SDL touch finger event.
    /// - Parameter event: The SDL touch finger event.
    internal init(event: SDL_TouchFingerEvent) {
        self.event = event
    }

    /// The unique identifier for this touch.
    ///
    /// Each finger touching the screen has a unique identifier that persists for the
    /// duration of that touch, from `touchesBegan` through `touchesEnded` or `touchesCancelled`.
    public var id: UInt64 { event.fingerID }

    /// The time when the touch occurred, in seconds since an arbitrary reference point.
    ///
    /// Use this value to determine the relative timing between touches or to calculate
    /// touch velocity.
    public var timestamp: TimeInterval { Double(event.timestamp) / 1e9 }

    /// The force of the touch, where 1.0 represents average pressure.
    ///
    /// Values less than 1.0 indicate lighter pressure, while values greater than 1.0
    /// indicate harder pressure. Not all devices support pressure sensitivity.
    public var force: Float { event.pressure }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        return lhs.event.timestamp == rhs.event.timestamp && lhs.event.fingerID == rhs.event.fingerID
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(event.timestamp)
        hasher.combine(event.fingerID)
    }

    /// Returns the current location of the touch in a node's coordinate system.
    ///
    /// - Parameter node: The node whose coordinate system should be used. Pass `nil`
    ///   to get the location in scene coordinates.
    /// - Returns: The touch location in the specified coordinate system.
    ///
    /// When `node` is `nil`, returns the location in scene coordinates (points from
    /// the bottom-left corner of the window). When a node is provided, the location
    /// is transformed into that node's local coordinate system.
    public func location(in node: Node?) -> Point {
        // SDL finger coordinates are normalized over the whole window, but the scene lays out inside
        // the (possibly pillarboxed) content area, so map through the full window and subtract the
        // content offset. When not letterboxed, `fullWindowSize == windowSize` and offset is `.zero`.
        let fullWindowSize = Director.shared.fullWindowSize
        let sceneLocation = Point(
            x: Double(event.x) * fullWindowSize.width,
            y: Double(event.y) * fullWindowSize.height
        ) - Director.shared.viewport.origin

        if let node {
            return node.worldTransform.inverse * sceneLocation
        } else {
            return sceneLocation
        }
    }

    /// Returns the previous location of the touch in a node's coordinate system.
    ///
    /// - Parameter node: The node whose coordinate system should be used. Pass `nil`
    ///   to get the location in scene coordinates.
    /// - Returns: The previous touch location in the specified coordinate system.
    ///
    /// This method is useful for tracking touch movement. The previous location
    /// represents where the touch was before the current event. For `touchesBegan`
    /// events, this will be the same as ``location(in:)``.
    public func previousLocation(in node: Node?) -> Point {
        let fullWindowSize = Director.shared.fullWindowSize
        let sceneLocation = Point(
            x: Double(event.x - event.dx) * fullWindowSize.width,
            y: Double(event.y - event.dy) * fullWindowSize.height
        ) - Director.shared.viewport.origin

        if let node {
            return node.worldTransform.inverse * sceneLocation
        } else {
            return sceneLocation
        }
    }
}
