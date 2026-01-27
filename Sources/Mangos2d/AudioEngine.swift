import SDLMixer

@MainActor
public class AudioEngine {
    /// The singleton AudioEngine instance.
    public static let shared = AudioEngine()

    private let mixer: OpaquePointer

    private var _backgroundMusicTrack: OpaquePointer?
    private var backgroundMusicTrack: OpaquePointer {
        if _backgroundMusicTrack == nil {
            _backgroundMusicTrack = try! sdlCall(MIX_CreateTrack(mixer))
        }

        return _backgroundMusicTrack!
    }

    private var effectAudio: [String: OpaquePointer] = [:]

    /// The volume of background music. 0 = silent, 1 = normal.
    public var backgroundMusicVolume: Float {
        get { MIX_GetTrackGain(backgroundMusicTrack) }
        set { try! sdlCall(MIX_SetTrackGain(backgroundMusicTrack, newValue)) }
    }

    private init() {
        mixer = try! sdlCall(MIX_CreateMixerDevice(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, nil))
    }

    isolated deinit {
        for (_, audio) in effectAudio {
            MIX_DestroyAudio(audio)
        }

        if let _backgroundMusicTrack {
            MIX_DestroyTrack(_backgroundMusicTrack)
        }

        MIX_DestroyMixer(mixer)
    }

    /// Plays background music, optionally with fade-in.
    /// - Parameters:
    ///   - path: The file path to the music file.
    ///   - looping: Whether the music should loop indefinitely.
    ///   - fadeInDuration: Duration in seconds for the fade-in effect. Use 0 for instant start.
    public func playBackgroundMusic(at path: String, looping: Bool, fadeInDuration: Double = 0) {
        let audio = try! sdlCall(MIX_LoadAudio(mixer, path, false))
        try! sdlCall(MIX_StopTrack(backgroundMusicTrack, 0))
        try! sdlCall(MIX_SetTrackAudio(backgroundMusicTrack, audio))
        try! sdlCall(MIX_DestroyAudio(audio))

        let properties = try! sdlCall(SDL_CreateProperties())
        try! sdlCall(SDL_SetNumberProperty(properties, MIX_PROP_PLAY_LOOPS_NUMBER, looping ? -1 : 0))

        if fadeInDuration > 0 {
            let fadeInMs = Int64(fadeInDuration * 1000)
            try! sdlCall(SDL_SetNumberProperty(properties, MIX_PROP_PLAY_FADE_IN_MILLISECONDS_NUMBER, fadeInMs))
        }

        try! sdlCall(MIX_PlayTrack(backgroundMusicTrack, properties))
        SDL_DestroyProperties(properties)
    }

    /// Stops the currently playing background music.
    /// - Parameter fadeOutDuration: Duration in seconds for the fade-out effect. Use 0 for instant stop.
    public func stopBackgroundMusic(fadeOutDuration: Double = 0) {
        guard let track = _backgroundMusicTrack else { return }

        let fadeOutFrames = fadeOutDuration > 0 ? MIX_TrackMSToFrames(track, Int64(fadeOutDuration * 1000)) : 0
        try! sdlCall(MIX_StopTrack(track, fadeOutFrames))
    }

    public func playEffect(at path: String) {
        let audio = loadEffect(at: path)
        try! sdlCall(MIX_PlayAudio(mixer, audio))
    }

    public func preloadEffect(at path: String) {
        loadEffect(at: path)
    }

    @discardableResult
    private func loadEffect(at path: String) -> OpaquePointer {
        if let audio = effectAudio[path] {
            return audio
        }

        let audio = try! sdlCall(MIX_LoadAudio(mixer, path, false))
        effectAudio[path] = audio
        return audio
    }
}
