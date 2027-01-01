import Foundation

extension Action {
    /// Creates an action that plays a sound effect.
    ///
    /// The action crashes if the file is missing or can't be played, as actions have no way to report an error. Use
    /// `AudioEngine` directly to handle it.
    /// - Parameters:
    ///   - path: The path to the sound file.
    ///   - wait: If `true`, the action's duration matches the sound's length.
    ///           Currently ignored — the action completes immediately.
    public static func playEffect(at path: String, waitForCompletion wait: Bool = false) -> Action {
        return .run {
            try! AudioEngine.shared.playEffect(at: path)
        }
    }
}
