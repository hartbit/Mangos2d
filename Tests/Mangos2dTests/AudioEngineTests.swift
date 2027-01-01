import Testing
import Foundation
import SDL
import SDLMixer
@testable import Mangos2d

/// Plays real files with SDL's "dummy" audio driver, which is silent.
@Suite(.usingRealSDL)
@MainActor
final class AudioEngineFileTests {
    private let directory: URL
    private let engine: AudioEngine

    init() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        SDL_SetHint(SDL_HINT_AUDIO_DRIVER, "dummy")
        try sdlCall(MIX_Init())
        engine = AudioEngine()
    }

    deinit {
        try? FileManager.default.removeItem(at: directory)
    }

    private func makeFile(_ contents: Data) throws -> String {
        let url = directory.appendingPathComponent("sound.wav")
        try contents.write(to: url)
        return url.path
    }

    /// A tenth of a second of silence, as 8-bit mono WAV data.
    private var silence: Data {
        let sampleCount: UInt32 = 800
        var data = Data("RIFF".utf8)
        func append(_ value: UInt32, byteCount: Int) {
            withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0.prefix(byteCount)) }
        }
        append(36 + sampleCount, byteCount: 4)
        data.append(Data("WAVEfmt ".utf8))
        append(16, byteCount: 4) // Size of this chunk
        append(1, byteCount: 2) // PCM
        append(1, byteCount: 2) // Channels
        append(8000, byteCount: 4) // Sample rate
        append(8000, byteCount: 4) // Bytes per second
        append(1, byteCount: 2) // Bytes per sample
        append(8, byteCount: 2) // Bits per sample
        data.append(Data("data".utf8))
        append(sampleCount, byteCount: 4)
        data.append(Data(repeating: 128, count: Int(sampleCount)))
        return data
    }

    @Test
    func playsValidFiles() throws {
        let path = try makeFile(silence)

        try engine.preloadEffect(at: path)
        try engine.playEffect(at: path)
        try engine.playBackgroundMusic(at: path, looping: true, fadeInDuration: 0.1)
        try engine.playBackgroundMusic(at: path, looping: false)
        engine.stopBackgroundMusic(fadeOutDuration: 0.1)
    }

    @Test
    func throwsForMissingFiles() {
        let path = directory.appendingPathComponent("missing.wav").path

        for error in [
            #expect(throws: AssetError.self) { try engine.preloadEffect(at: path) },
            #expect(throws: AssetError.self) { try engine.playEffect(at: path) },
            #expect(throws: AssetError.self) { try engine.playBackgroundMusic(at: path, looping: true) },
        ] {
            #expect(error?.path == path)
        }
    }

    @Test
    func throwsForInvalidFiles() throws {
        let path = try makeFile(Data("not a sound".utf8))

        #expect(throws: AssetError.self) { try engine.preloadEffect(at: path) }
        #expect(throws: AssetError.self) { try engine.playEffect(at: path) }
        #expect(throws: AssetError.self) { try engine.playBackgroundMusic(at: path, looping: true) }
    }
}

// Exit tests aren't available on Android.
#if !os(Android)
struct AudioEngineFadeTests {
    @Test(arguments: [Double.nan, .infinity])
    func crashesOnInvalidFadeInDuration(duration: Double) async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) { @MainActor [duration = duration as Double] in
            try AudioEngine.shared.playBackgroundMusic(at: "music.wav", looping: false, fadeInDuration: duration)
        }
        expectMessage("Can't fade music for a duration of \(duration)", in: result)
    }

    @Test(arguments: [Double.nan, .infinity])
    func crashesOnInvalidFadeOutDuration(duration: Double) async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) { @MainActor [duration = duration as Double] in
            AudioEngine.shared.stopBackgroundMusic(fadeOutDuration: duration)
        }
        expectMessage("Can't fade music for a duration of \(duration)", in: result)
    }

    @Test
    func playEffectActionCrashesWithThePath() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) { @MainActor in
            SDL_SetHint(SDL_HINT_AUDIO_DRIVER, "dummy")
            try sdlCall(MIX_Init())
            let node = Node()
            node.run(.playEffect(at: "/missing.wav"))
            node.update(deltaTime: 0.1)
        }
        expectMessage("/missing.wav: ", in: result)
    }
}
#endif
