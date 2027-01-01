import Testing
import Foundation
import Mockable
@testable import Mangos2d

/// Checks how preferences are read from and written to a real file.
@Suite(.usingRealSDL)
@MainActor
final class UserPreferencesFileTests {
    private let directory: URL
    private var path: String { directory.path + "/preferences.json" }

    init() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: directory)
    }

    @Test(arguments: ["", #"{"key":"#, "[1]", "null", "not JSON"])
    func startsEmptyWhenFileIsDamaged(contents: String) throws {
        try contents.write(toFile: path, atomically: true, encoding: .utf8)

        let prefs = UserPreferences(filePath: path)

        #expect(prefs.dictionaryRepresentation().isEmpty)
    }

    @Test
    func startsEmptyWhenFileIsUnreadable() throws {
        // A directory exists at the path, but can't be read as a file.
        try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)

        let prefs = UserPreferences(filePath: path)

        #expect(prefs.dictionaryRepresentation().isEmpty)
    }

    @Test
    func canSaveAfterLoadingDamagedFile() async throws {
        try "".write(toFile: path, atomically: true, encoding: .utf8)
        let prefs = UserPreferences(filePath: path)
        prefs.set("value", forKey: "key")
        prefs.save()
        await prefs.cancelPendingSaveForUnitTests()

        #expect(UserPreferences(filePath: path).string(forKey: "key") == "value")
    }
}
