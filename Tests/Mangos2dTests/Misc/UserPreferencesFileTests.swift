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

    @Test
    func pendingSaveDoesNotReplaceANewerOne() async throws {
        let prefs = UserPreferences(filePath: path)
        prefs.set("old", forKey: "key")
        // Leave time for the debounced write to be scheduled, but not to happen.
        try await Task.sleep(for: .milliseconds(100))
        prefs.set("new", forKey: "key")
        prefs.save()
        try await Task.sleep(for: .milliseconds(900))

        #expect(UserPreferences(filePath: path).string(forKey: "key") == "new")
    }

    @Test
    func savingWithoutChangesLeavesADamagedFileAlone() throws {
        try "damaged".write(toFile: path, atomically: true, encoding: .utf8)

        UserPreferences(filePath: path).save()

        #expect(try String(contentsOfFile: path, encoding: .utf8) == "damaged")
    }

    @Test
    func savingReplacesTheFileAndLeavesNoOther() async throws {
        let prefs = UserPreferences(filePath: path)
        for value in ["first", "second"] {
            prefs.set(value, forKey: "key")
            prefs.save()
        }
        await prefs.cancelPendingSaveForUnitTests()

        #expect(UserPreferences(filePath: path).string(forKey: "key") == "second")
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path) == ["preferences.json"])
    }
}

/// Checks that a number can be read as the other number type both before and after it was saved.
@Suite(.usingRealSDL)
@MainActor
struct UserPreferencesNumberTests {
    private func reload(_ prefs: UserPreferences, from path: String) async -> UserPreferences {
        prefs.save()
        await prefs.cancelPendingSaveForUnitTests()
        return UserPreferences(filePath: path)
    }

    @Test
    func wholeNumbersCanBeReadAsTheOtherType() async throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path
        defer { try? FileManager.default.removeItem(atPath: path) }
        let prefs = UserPreferences(filePath: path)
        prefs.register(defaults: ["defaultInt": 1, "defaultDouble": 2.0])
        prefs.set(80, forKey: "int")
        prefs.set(80.0, forKey: "double")

        #expect(prefs.double(forKey: "defaultInt") == 1)
        #expect(prefs.integer(forKey: "defaultDouble") == 2)
        for prefs in [prefs, await reload(prefs, from: path)] {
            #expect(prefs.double(forKey: "int") == 80)
            #expect(prefs.integer(forKey: "double") == 80)
        }
    }
}

// Exit tests aren't available on Android.
#if !os(Android)
struct UserPreferencesMisuseTests {
    @Test
    func readingAsAnotherTypeNamesTheKeyAndTypes() async throws {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) { @MainActor in
            let prefs = UserPreferences(filePath: "/nonexistent/preferences.json")
            prefs.set("loud", forKey: "volume")
            _ = prefs.double(forKey: "volume")
        }
        expectMessage("'volume' was read as Double, but its value loud is of type String", in: result)
    }

    @Test
    func readingAFractionAsAnIntegerCrashes() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) { @MainActor in
            let prefs = UserPreferences(filePath: "/nonexistent/preferences.json")
            prefs.set(80.5, forKey: "volume")
            _ = prefs.integer(forKey: "volume")
        }
        expectMessage("'volume' was read as Int, but its value 80.5 is of type Double", in: result)
    }

    @Test
    func settingNaNNamesTheKey() async throws {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) { @MainActor in
            UserPreferences(filePath: "/nonexistent/preferences.json").set(Double.nan, forKey: "volume")
        }
        expectMessage("'volume' can't be saved: JSON can't store the value nan", in: result)
    }

    @Test
    func settingNestedInfinityCrashes() async {
        let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) { @MainActor in
            let prefs = UserPreferences(filePath: "/nonexistent/preferences.json")
            prefs.set(["levels": [1.0, Double.infinity]], forKey: "volumes")
        }
        expectMessage("'volumes' can't be saved: JSON can't store the value inf", in: result)
    }
}
#endif

@Suite(.mockingSDL)
@MainActor
struct UserPreferencesWithoutFolderTests {
    @Test
    func keepsPreferencesInMemory() async {
        given(mockSDL).getPrefPath(org: .any, app: .any).willThrow(SDLError(message: "No folder"))
        let prefs = UserPreferences()

        prefs.set("value", forKey: "key")
        prefs.save()
        await prefs.cancelPendingSaveForUnitTests()

        #expect(prefs.string(forKey: "key") == "value")
        verify(mockSDL).saveFile(data: .any, at: .any).called(0)
    }
}

@Suite(.mockingSDL)
@MainActor
struct UserPreferencesInterruptedSaveTests {
    @Test
    func failedWriteLeavesTheFileUntouched() async {
        given(mockSDL).getPathInfo(at: .any).willReturn(nil)
        given(mockSDL).saveFile(data: .any, at: .any).willThrow(SDLError(message: "Disk full"))
        let prefs = UserPreferences(filePath: "preferences.json")

        prefs.set("value", forKey: "key")
        prefs.save()
        await prefs.cancelPendingSaveForUnitTests()

        verify(mockSDL).saveFile(data: .any, at: .value("preferences.json")).called(0)
        verify(mockSDL).renamePath(.any, to: .any).called(0)
    }
}
