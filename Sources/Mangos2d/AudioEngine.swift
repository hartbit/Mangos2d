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

    public func playBackgroundMusic(at path: String, looping: Bool) {
        let audio = try! sdlCall(MIX_LoadAudio(mixer, path, false))
        try! sdlCall(MIX_StopTrack(backgroundMusicTrack, 0))
        try! sdlCall(MIX_SetTrackAudio(backgroundMusicTrack, audio))
        try! sdlCall(MIX_DestroyAudio(audio))

        let properties = try! sdlCall(SDL_CreateProperties())
        try! sdlCall(SDL_SetNumberProperty(properties, MIX_PROP_PLAY_LOOPS_NUMBER, looping ? -1 : 0))
        try! sdlCall(MIX_PlayTrack(backgroundMusicTrack, properties))
        SDL_DestroyProperties(properties)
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
