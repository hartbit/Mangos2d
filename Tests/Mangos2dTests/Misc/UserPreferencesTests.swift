import Testing
import Foundation
import Mockable
import SDL
@testable import Mangos2d

@Suite(.mockingSDL)
struct UserPreferencesTests {

    // MARK: - Basic Operations Tests

    @MainActor
    @Suite
    class BasicOperationsTests {
        let prefs: UserPreferences

        init() {
            given(mockSDL).getPrefPath(org: .any, app: .any)
                .willReturn("/mock/pref/path/")
            given(mockSDL).getPathInfo(at: .any)
                .willReturn(nil)

            prefs = UserPreferences()
        }

        @Test
        func setAndGetString() async throws {
            prefs.set("test", forKey: "key")

            #expect(prefs.string(forKey: "key") == "test")

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func setAndGetInt() async throws {
            prefs.set(42, forKey: "key")

            #expect(prefs.integer(forKey: "key") == 42)

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func setAndGetDouble() async throws {
            prefs.set(3.14, forKey: "key")

            #expect(prefs.double(forKey: "key").isApproximatelyEqual(to: 3.14))

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func setAndGetBool() async throws {
            prefs.set(true, forKey: "key")

            #expect(prefs.bool(forKey: "key") == true)

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func setAndGetArray() async throws {
            prefs.set(["a", "b", "c"], forKey: "key")

            #expect(prefs.array(forKey: "key") as? [String] == ["a", "b", "c"])

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func setAndGetDictionary() async throws {
            prefs.set(["name": "Alice", "age": 30], forKey: "key")

            let dict = prefs.object(forKey: "key")
            #expect(dict?["name"] as? String == "Alice")
            #expect(dict?["age"] as? Int == 30)

            await prefs.cancelPendingSaveForUnitTests()
        }
    }

    // MARK: - Register Defaults Tests

    @MainActor
    @Suite
    struct RegisterDefaultsTests {
        let prefs: UserPreferences

        init() {
            given(mockSDL).getPrefPath(org: .any, app: .any)
                .willReturn("/mock/pref/path/")
            given(mockSDL).getPathInfo(at: .any)
                .willReturn(nil)

            prefs = UserPreferences()
        }

        @Test
        func registerDefaultsReturnsDefaultWhenKeyNotSet() async {
            prefs.register(defaults: ["defaultKey1": "defaultValue"])

            #expect(prefs.string(forKey: "defaultKey1") == "defaultValue")

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func setValueOverridesRegisteredDefault() async {
            prefs.register(defaults: ["defaultKey2": "defaultValue"])
            prefs.set("actualValue", forKey: "defaultKey2")

            #expect(prefs.string(forKey: "defaultKey2") == "actualValue")

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func registeredDefaultForInt() async {
            prefs.register(defaults: ["count": 10])

            #expect(prefs.integer(forKey: "count") == 10)

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func registeredDefaultForBool() async {
            prefs.register(defaults: ["enabled": true])

            #expect(prefs.bool(forKey: "enabled") == true)

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func registeredDefaultForDouble() async {
            prefs.register(defaults: ["ratio": 0.75])

            #expect(prefs.double(forKey: "ratio").isApproximatelyEqual(to: 0.75))

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func registeredDefaultForArray() async {
            prefs.register(defaults: ["items": [1, 2, 3]])

            let array = prefs.array(forKey: "items") as? [Int]
            #expect(array == [1, 2, 3])

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func multipleCalls() async {
            prefs.register(defaults: ["key1": 42])
            prefs.register(defaults: ["key2": true])
            prefs.register(defaults: ["key1": 24])

            #expect(prefs.integer(forKey: "key1") == 24)
            #expect(prefs.bool(forKey: "key2") == true)

            await prefs.cancelPendingSaveForUnitTests()
        }
    }

    // MARK: - Load Tests

    @MainActor
    @Suite
    struct LoadTests {
        init() {
            given(mockSDL).getPrefPath(org: .any, app: .any)
                .willReturn("/mock/pref/path/")
        }

        @Test
        func fileExists() async {
            given(mockSDL).getPathInfo(at: .any)
                .willReturn(SDL_PathInfo())
            given(mockSDL).loadFile(at: .any)
                .willProduce { _ in
                    """
                    {
                        "string": "test",
                        "int": 42,
                        "double": 3.14,
                        "bool": true,
                        "array": [1, 2],
                        "object": { "sub": "value" }
                    }
                    """.data(using: .utf8)!
                }

            let prefs = UserPreferences()

            #expect(prefs.string(forKey: "string") == "test")
            #expect(prefs.integer(forKey: "int") == 42)
            #expect(prefs.double(forKey: "double").isApproximatelyEqual(to: 3.14))
            #expect(prefs.bool(forKey: "bool") == true)
            let array = prefs.array(forKey: "array") as? [Int]
            #expect(array == [1, 2])
            let dict = prefs.object(forKey: "object") as? [String: String]
            #expect(dict == ["sub": "value"])
        }
    }

    // MARK: - Save Tests

    @MainActor
    @Suite
    struct SaveTests {
        let prefs: UserPreferences

        init() {
            given(mockSDL).getPrefPath(org: .any, app: .any)
                .willReturn("/mock/pref/path/")
            given(mockSDL).getPathInfo(at: .any)
                .willReturn(nil)
            given(mockSDL).saveFile(data: .any, at: .any)
                .willProduce { _, _ in }
            given(mockSDL).renamePath(.any, to: .any)
                .willProduce { _, _ in }

            prefs = UserPreferences()
        }

        @Test
        func savesOnceAfterDebounceDelay() async throws {
            prefs.set("test", forKey: "key1")
            try await Task.sleep(for: .milliseconds(250))
            prefs.set("other", forKey: "key2")
            try await Task.sleep(for: .milliseconds(750))

            verify(mockSDL).saveFile(data: .any, at: .any).called(1)
            verify(mockSDL).saveFile(
                data: .value(#"{"key1":"test","key2":"other"}"#.data(using: .utf8)!),
                at: .any
            ).called(1)

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func saveWritesImmediatelyWithoutSuspending() async throws {
            prefs.set("test", forKey: "key")

            // save() is synchronous: the write has already happened by the time it returns,
            // with no suspension point in between.
            prefs.save()

            verify(mockSDL).saveFile(
                data: .value(#"{"key":"test"}"#.data(using: .utf8)!),
                at: .any
            ).called(1)

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func saveCancelsPendingDebouncedSave() async throws {
            prefs.set("test", forKey: "key")

            prefs.save()

            // No debounced write fires afterwards: save() cancelled the pending one, so the only
            // write on disk is its own synchronous one.
            try await Task.sleep(for: .milliseconds(750))

            verify(mockSDL).saveFile(data: .any, at: .any).called(1)

            await prefs.cancelPendingSaveForUnitTests()
        }
    }

    // MARK: - Removal Tests

    @MainActor
    @Suite
    struct RemovalTests {
        let prefs: UserPreferences

        init() {
            given(mockSDL).getPrefPath(org: .any, app: .any)
                .willReturn("/mock/pref/path/")
            given(mockSDL).getPathInfo(at: .any)
                .willReturn(nil)

            prefs = UserPreferences()
        }

        @Test
        func removeObjectRemovesValue() async {
            prefs.set("test", forKey: "key")
            prefs.removeObject(forKey: "key")

            #expect(prefs.string(forKey: "key") == nil)

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func removedKeyReturnsDefaultValues() async {
            prefs.set("test", forKey: "removedString")
            prefs.set(123, forKey: "removedInt")
            prefs.set(true, forKey: "removedBool")

            prefs.removeObject(forKey: "removedString")
            prefs.removeObject(forKey: "removedInt")
            prefs.removeObject(forKey: "removedBool")

            #expect(prefs.string(forKey: "removedString") == nil)
            #expect(prefs.integer(forKey: "removedInt") == 0)
            #expect(prefs.bool(forKey: "removedBool") == false)

            await prefs.cancelPendingSaveForUnitTests()
        }
    }

    // MARK: - Edge Case Tests

    @MainActor
    @Suite
    struct EdgeCaseTests {
        let prefs: UserPreferences

        init() {
            given(mockSDL).getPrefPath(org: .any, app: .any)
                .willReturn("/mock/pref/path/")
            given(mockSDL).getPathInfo(at: .any)
                .willReturn(nil)

            prefs = UserPreferences()
        }

        @Test
        func handlesEmptyString() async {
            prefs.set("", forKey: "key")

            #expect(prefs.string(forKey: "key") == "")

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func handlesEmptyArray() async {
            prefs.set([] as [String], forKey: "key")

            let array = prefs.array(forKey: "key") as? [String]
            #expect(array?.isEmpty == true)

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func handlesEmptyDictionary() async {
            prefs.set([:] as [String: String], forKey: "key")

            let dict = prefs.object(forKey: "key")
            #expect(dict?.isEmpty == true)

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func handlesSpecialCharactersInKeys() async {
            prefs.set("value", forKey: "key.with.dots")
            prefs.set("value", forKey: "key_with_underscores")
            prefs.set("value", forKey: "key-with-dashes")

            #expect(prefs.string(forKey: "key.with.dots") == "value")
            #expect(prefs.string(forKey: "key_with_underscores") == "value")
            #expect(prefs.string(forKey: "key-with-dashes") == "value")

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func handlesNestedDictionaries() async {
            let nested: [String: Any] = [
                "level1": [
                    "level2": [
                        "level3": "deep value"
                    ]
                ]
            ]

            prefs.set(nested, forKey: "key")

            let dict = prefs.object(forKey: "key")
            let level1 = dict?["level1"] as? [String: Any]
            let level2 = level1?["level2"] as? [String: Any]
            let level3 = level2?["level3"] as? String

            #expect(level3 == "deep value")

            await prefs.cancelPendingSaveForUnitTests()
        }

        @Test
        func handlesUnicodeStrings() async {
            let unicode = "Hello 世界 🌍"
            prefs.set(unicode, forKey: "key")

            #expect(prefs.string(forKey: "key") == unicode)

            await prefs.cancelPendingSaveForUnitTests()
        }
    }
}
