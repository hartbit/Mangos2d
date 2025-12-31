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

    private init() {
        mixer = try! sdlCall(MIX_CreateMixerDevice(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, nil))
    }

    isolated deinit {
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
}
