import Foundation

extension Action {
    /// Creates an action that plays a sound effect.
    /// - Parameters:
    ///   - path: The path to the sound file.
    ///   - wait: If `true`, the action's duration matches the sound's length.
    ///           Currently ignored — the action completes immediately.
    public static func playEffect(at path: String, waitForCompletion wait: Bool = false) -> Action {
        return .run {
            AudioEngine.shared.playEffect(at: path)
        }
    }
}
