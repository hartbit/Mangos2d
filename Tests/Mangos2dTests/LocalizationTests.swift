import Testing
import Foundation
import Mockable
import SDL
@testable import Mangos2d

@Suite(.mockingSDL)
struct LocalizationTests {

    // MARK: - String Lookup

    @MainActor
    @Suite
    struct StringLookupTests {
        let loc: Localization

        init() throws {
            let enJSON = """
            {"greeting": "Hello", "farewell": "Goodbye"}
            """.data(using: .utf8)!

            let frJSON = """
            {"greeting": "Bonjour"}
            """.data(using: .utf8)!

            // Default language file exists
            given(mockSDL).loadFile(at: .value("Localizations/en.json"))
                .willReturn(enJSON)

            // User prefers French
            given(mockSDL).getPreferredLocales()
                .willReturn([(language: "fr", country: nil)])

            // French file exists
            given(mockSDL).getPathInfo(at: .value("Localizations/fr.json"))
                .willReturn(SDL_PathInfo())
            given(mockSDL).loadFile(at: .value("Localizations/fr.json"))
                .willReturn(frJSON)

            loc = Localization()
            try loc.load(fromDirectoryAtPath: "Localizations", defaultLanguage: "en")
        }

        @Test
        func returnsValueFromCurrentLanguage() {
            #expect(loc.string(forKey: "greeting") == "Bonjour")
        }

        @Test
        func fallsBackToDefaultLanguage() {
            #expect(loc.string(forKey: "farewell") == "Goodbye")
        }

        @Test
        func returnsKeyWhenNotFound() throws {
            #expect(loc.string(forKey: "unknown_key") == "unknown_key")
        }
    }

    // MARK: - Interpolation

    @MainActor
    @Suite
    struct InterpolationTests {
        let loc: Localization

        init() throws {
            let enJSON = """
            {"music": "Music: %@", "greeting": "Hello %@, welcome to %@"}
            """.data(using: .utf8)!

            given(mockSDL).loadFile(at: .value("Localizations/en.json"))
                .willReturn(enJSON)
            given(mockSDL).getPreferredLocales()
                .willReturn([])

            loc = Localization()
            try loc.load(fromDirectoryAtPath: "Localizations", defaultLanguage: "en")
        }

        @Test
        func singleArgument() {
            #expect(loc.string(forKey: "music", "On") == "Music: On")
        }

        @Test
        func multipleArguments() {
            #expect(loc.string(forKey: "greeting", "Alice", "Wonderland") == "Hello Alice, welcome to Wonderland")
        }
    }

    // MARK: - Locale Resolution

    @MainActor
    @Suite
    struct LocaleResolutionTests {
        @Test
        func picksFirstMatchingFile() throws {
            let enJSON = """
            {"key": "en"}
            """.data(using: .utf8)!
            let deJSON = """
            {"key": "de"}
            """.data(using: .utf8)!

            given(mockSDL).loadFile(at: .value("Loc/en.json"))
                .willReturn(enJSON)

            // User prefers Japanese then German
            given(mockSDL).getPreferredLocales()
                .willReturn([
                    (language: "ja", country: nil),
                    (language: "de", country: nil)
                ])

            // Japanese file does not exist
            given(mockSDL).getPathInfo(at: .value("Loc/ja.json"))
                .willReturn(nil)

            // German file exists
            given(mockSDL).getPathInfo(at: .value("Loc/de.json"))
                .willReturn(SDL_PathInfo())
            given(mockSDL).loadFile(at: .value("Loc/de.json"))
                .willReturn(deJSON)

            let loc = Localization()
            try loc.load(fromDirectoryAtPath: "Loc", defaultLanguage: "en")

            #expect(loc.string(forKey: "key") == "de")
        }

        @Test
        func fallsBackToDefaultWhenNoLocaleMatches() throws {
            let enJSON = """
            {"key": "en"}
            """.data(using: .utf8)!

            given(mockSDL).loadFile(at: .value("Loc/en.json"))
                .willReturn(enJSON)

            given(mockSDL).getPreferredLocales()
                .willReturn([(language: "ja", country: nil)])

            given(mockSDL).getPathInfo(at: .value("Loc/ja.json"))
                .willReturn(nil)

            let loc = Localization()
            try loc.load(fromDirectoryAtPath: "Loc", defaultLanguage: "en")

            #expect(loc.string(forKey: "key") == "en")
        }

        @Test
        func triesLanguageCountryBeforeBareLanguage() throws {
            let enJSON = """
            {"key": "en"}
            """.data(using: .utf8)!
            let ptBRJSON = """
            {"key": "pt-BR"}
            """.data(using: .utf8)!

            given(mockSDL).loadFile(at: .value("Loc/en.json"))
                .willReturn(enJSON)

            given(mockSDL).getPreferredLocales()
                .willReturn([(language: "pt", country: "BR")])

            // pt-BR exists
            given(mockSDL).getPathInfo(at: .value("Loc/pt-BR.json"))
                .willReturn(SDL_PathInfo())
            given(mockSDL).loadFile(at: .value("Loc/pt-BR.json"))
                .willReturn(ptBRJSON)

            let loc = Localization()
            try loc.load(fromDirectoryAtPath: "Loc", defaultLanguage: "en")

            #expect(loc.string(forKey: "key") == "pt-BR")
        }

        @Test
        func fallsBackToBareLanguageWhenCountryNotFound() throws {
            let enJSON = """
            {"key": "en"}
            """.data(using: .utf8)!
            let ptJSON = """
            {"key": "pt"}
            """.data(using: .utf8)!

            given(mockSDL).loadFile(at: .value("Loc/en.json"))
                .willReturn(enJSON)

            given(mockSDL).getPreferredLocales()
                .willReturn([(language: "pt", country: "BR")])

            // pt-BR does not exist
            given(mockSDL).getPathInfo(at: .value("Loc/pt-BR.json"))
                .willReturn(nil)

            // pt exists
            given(mockSDL).getPathInfo(at: .value("Loc/pt.json"))
                .willReturn(SDL_PathInfo())
            given(mockSDL).loadFile(at: .value("Loc/pt.json"))
                .willReturn(ptJSON)

            let loc = Localization()
            try loc.load(fromDirectoryAtPath: "Loc", defaultLanguage: "en")

            #expect(loc.string(forKey: "key") == "pt")
        }

        @Test
        func chineseSimplifiedMapping() throws {
            let enJSON = """
            {"key": "en"}
            """.data(using: .utf8)!
            let zhHansJSON = """
            {"key": "zh-Hans"}
            """.data(using: .utf8)!

            given(mockSDL).loadFile(at: .value("Loc/en.json"))
                .willReturn(enJSON)

            given(mockSDL).getPreferredLocales()
                .willReturn([(language: "zh", country: "CN")])

            // zh-CN does not exist
            given(mockSDL).getPathInfo(at: .value("Loc/zh-CN.json"))
                .willReturn(nil)

            // zh-Hans exists
            given(mockSDL).getPathInfo(at: .value("Loc/zh-Hans.json"))
                .willReturn(SDL_PathInfo())
            given(mockSDL).loadFile(at: .value("Loc/zh-Hans.json"))
                .willReturn(zhHansJSON)

            let loc = Localization()
            try loc.load(fromDirectoryAtPath: "Loc", defaultLanguage: "en")

            #expect(loc.string(forKey: "key") == "zh-Hans")
        }
    }

    // MARK: - Invalid Files

    @MainActor
    @Suite
    struct InvalidFileTests {
        private let loc = Localization()
        private let valid = Data(#"{"greeting": "Hello"}"#.utf8)

        @Test
        func throwsWhenDefaultLanguageIsMissing() {
            given(mockSDL).loadFile(at: .any).willThrow(SDLError(message: "No such file"))

            let error = #expect(throws: AssetError.self) {
                try loc.load(fromDirectoryAtPath: "Localizations", defaultLanguage: "en")
            }
            #expect(error?.path == "Localizations/en.json")
        }

        @Test
        func throwsWhenDefaultLanguageIsInvalid() {
            given(mockSDL).loadFile(at: .any).willReturn(Data("[]".utf8))

            #expect(throws: AssetError.self) {
                try loc.load(fromDirectoryAtPath: "Localizations", defaultLanguage: "en")
            }
        }

        @Test
        func usesDefaultLanguageWhenPreferredOneIsInvalid() throws {
            given(mockSDL).loadFile(at: .value("Localizations/en.json")).willReturn(valid)
            given(mockSDL).loadFile(at: .value("Localizations/fr.json")).willReturn(Data("[]".utf8))
            given(mockSDL).getPreferredLocales().willReturn([(language: "fr", country: nil)])
            given(mockSDL).getPathInfo(at: .any).willReturn(SDL_PathInfo())

            try loc.load(fromDirectoryAtPath: "Localizations", defaultLanguage: "en")

            #expect(loc.string(forKey: "greeting") == "Hello")
        }
    }
}
