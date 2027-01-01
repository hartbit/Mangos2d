import SDLMixer

@MainActor
public class AudioEngine {
    /// The singleton AudioEngine instance.
    public static let shared = AudioEngine()

    /// The mixer, or nil if no playback device could be opened, in which case the engine plays nothing.
    private let mixer: OpaquePointer?

    private var _backgroundMusicTrack: OpaquePointer?
    private var backgroundMusicTrack: OpaquePointer? {
        guard let mixer else { return nil }

        if _backgroundMusicTrack == nil {
            _backgroundMusicTrack = try! sdlCall(MIX_CreateTrack(mixer))
        }

        return _backgroundMusicTrack
    }

    private var effectAudio: [String: OpaquePointer] = [:]

    /// The volume of background music. 0 = silent, 1 = normal.
    public var backgroundMusicVolume: Float {
        get { backgroundMusicTrack.map { MIX_GetTrackGain($0) } ?? 0 }
        set {
            guard let track = backgroundMusicTrack else { return }
            try! sdlCall(MIX_SetTrackGain(track, newValue))
        }
    }

    internal init() {
        do {
            mixer = try sdlCall(MIX_CreateMixerDevice(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, nil))
        } catch {
            // Some environments (e.g. simulators without an audio output) have no playback device.
            logWarn("AudioEngine: no playback device, audio is disabled (\(error))")
            mixer = nil
        }
    }

    isolated deinit {
        for (_, audio) in effectAudio {
            MIX_DestroyAudio(audio)
        }

        if let _backgroundMusicTrack {
            MIX_DestroyTrack(_backgroundMusicTrack)
        }

        if let mixer {
            MIX_DestroyMixer(mixer)
        }
    }

    /// Plays background music, optionally with fade-in.
    /// - Parameters:
    ///   - path: The file path to the music file.
    ///   - looping: Whether the music should loop indefinitely.
    ///   - fadeInDuration: Duration in seconds for the fade-in effect. Use 0 for instant start.
    /// - Throws: An ``AssetError`` if the file is missing or can't be played.
    public func playBackgroundMusic(at path: String, looping: Bool, fadeInDuration: Double = 0) throws {
        let fadeInMs = milliseconds(from: fadeInDuration)
        guard let mixer, let backgroundMusicTrack else { return }

        let audio = try loadingAsset(at: path) { try sdlCall(MIX_LoadAudio(mixer, path, false)) }
        // The track keeps its own reference to the audio.
        defer { MIX_DestroyAudio(audio) }
        try! sdlCall(MIX_StopTrack(backgroundMusicTrack, 0))
        // SDL_mixer only decodes the sound here and when it starts playing, so both fail for a damaged file.
        try loadingAsset(at: path) { try sdlCall(MIX_SetTrackAudio(backgroundMusicTrack, audio)) }

        let properties = try! sdlCall(SDL_CreateProperties())
        defer { SDL_DestroyProperties(properties) }
        try! sdlCall(SDL_SetNumberProperty(properties, MIX_PROP_PLAY_LOOPS_NUMBER, looping ? -1 : 0))

        if fadeInMs > 0 {
            try! sdlCall(SDL_SetNumberProperty(properties, MIX_PROP_PLAY_FADE_IN_MILLISECONDS_NUMBER, fadeInMs))
        }

        try loadingAsset(at: path) { try sdlCall(MIX_PlayTrack(backgroundMusicTrack, properties)) }
    }

    /// Stops the currently playing background music.
    /// - Parameter fadeOutDuration: Duration in seconds for the fade-out effect. Use 0 for instant stop.
    public func stopBackgroundMusic(fadeOutDuration: Double = 0) {
        let fadeOutMs = milliseconds(from: fadeOutDuration)
        guard let track = _backgroundMusicTrack else { return }

        let fadeOutFrames = fadeOutMs > 0 ? MIX_TrackMSToFrames(track, fadeOutMs) : 0
        try! sdlCall(MIX_StopTrack(track, fadeOutFrames))
    }

    /// Plays a sound effect, loading it first if necessary.
    /// - Parameter path: The file path to the sound.
    /// - Throws: An ``AssetError`` if the file is missing or can't be played.
    public func playEffect(at path: String) throws {
        guard let mixer, let audio = try loadEffect(at: path) else { return }
        try loadingAsset(at: path) { try sdlCall(MIX_PlayAudio(mixer, audio)) }
    }

    /// Loads a sound effect, so that it plays without delay later.
    /// - Parameter path: The file path to the sound.
    /// - Throws: An ``AssetError`` if the file is missing or invalid.
    public func preloadEffect(at path: String) throws {
        try loadEffect(at: path)
    }

    private func milliseconds(from duration: Double) -> Int64 {
        guard let milliseconds = Int64(exactly: (duration * 1000).rounded(.towardZero)) else {
            fatalError("Can't fade music for a duration of \(duration)")
        }
        return milliseconds
    }

    @discardableResult
    private func loadEffect(at path: String) throws -> OpaquePointer? {
        guard let mixer else { return nil }

        if let audio = effectAudio[path] {
            return audio
        }

        let audio = try loadingAsset(at: path) { try sdlCall(MIX_LoadAudio(mixer, path, false)) }
        effectAudio[path] = audio
        return audio
    }
}
