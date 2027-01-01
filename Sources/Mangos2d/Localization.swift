import Foundation

/// A localization system that loads translated strings from JSON files.
///
/// `Localization` provides string lookup with fallback support. It loads
/// a default language file and optionally a user-preferred language file,
/// falling back through preferred → default → key.
///
/// ## Usage
/// ```swift
/// // Load at startup
/// try Localization.shared.load(fromDirectoryAtPath: "Assets/Localizations", defaultLanguage: "en")
///
/// // Look up strings
/// let title = Localization.shared.string(forKey: "menu_play")
///
/// // With interpolation
/// let music = Localization.shared.string(forKey: "menu_music", "On")
///
/// // Convenience free function
/// let title = t("menu_play")
/// ```
@MainActor
public final class Localization {
    /// The shared singleton instance.
    public static let shared = Localization()

    private var strings: [String: String] = [:]
    private var fallbackStrings: [String: String] = [:]

    internal init() {}

    /// Loads localization files from the specified directory.
    ///
    /// Loads the default language as a fallback, then attempts to find and load
    /// the user's preferred language based on system locale settings. If the file of the
    /// preferred language is invalid, an error is logged and the default language is used.
    ///
    /// - Parameters:
    ///   - directoryPath: The path to the directory containing `{lang}.json` files.
    ///   - defaultLanguage: The language code to use as a fallback (e.g. `"en"`).
    /// - Throws: An ``AssetError`` if the file of the default language is missing or invalid.
    public func load(fromDirectoryAtPath directoryPath: String, defaultLanguage: String) throws {
        // Load fallback strings
        let fallbackPath = "\(directoryPath)/\(defaultLanguage).json"
        fallbackStrings = try loadStrings(at: fallbackPath)

        // Get user's preferred locales
        let locales = sdl.getPreferredLocales()

        // Try to find a matching language file
        for locale in locales {
            for candidate in candidates(for: locale) {
                let candidatePath = "\(directoryPath)/\(candidate).json"
                if sdl.getPathInfo(at: candidatePath) != nil {
                    do {
                        strings = try loadStrings(at: candidatePath)
                        logInfo("Localization: resolved language '\(candidate)'")
                    } catch {
                        strings = fallbackStrings
                        logError("Localization: using default language '\(defaultLanguage)', as \(error)")
                    }
                    return
                }
            }
        }

        // No preferred locale matched; use default
        strings = fallbackStrings
        logInfo("Localization: using default language '\(defaultLanguage)'")
    }

    /// Returns the localized string for the given key.
    ///
    /// Looks up the key in the current language, then the fallback language.
    /// Returns the key itself if no translation is found.
    public func string(forKey key: String) -> String {
        strings[key] ?? fallbackStrings[key] ?? key
    }

    /// Returns the localized string for the given key with `%@` placeholders replaced.
    ///
    /// Each `%@` placeholder is replaced in order by the corresponding argument.
    public func string(forKey key: String, _ arguments: String...) -> String {
        var result = string(forKey: key)
        for argument in arguments {
            if let range = result.range(of: "%@") {
                result.replaceSubrange(range, with: argument)
            }
        }
        return result
    }

    // MARK: - Private

    private func loadStrings(at path: String) throws -> [String: String] {
        return try loadingAsset(at: path) {
            try JSONDecoder().decode([String: String].self, from: sdl.loadFile(at: path))
        }
    }

    private static let chineseScriptMapping: [String: String] = [
        "CN": "zh-Hans",
        "SG": "zh-Hans",
        "TW": "zh-Hant",
        "HK": "zh-Hant",
        "MO": "zh-Hant",
    ]

    private func candidates(for locale: (language: String, country: String?)) -> [String] {
        var result: [String] = []

        if let country = locale.country {
            // language-country (e.g. "en-US")
            result.append("\(locale.language)-\(country)")

            // Chinese script mapping (e.g. zh + CN → zh-Hans)
            if locale.language == "zh", let script = Self.chineseScriptMapping[country] {
                result.append(script)
            }
        }

        // Bare language (e.g. "fr")
        result.append(locale.language)

        return result
    }
}

/// Returns the localized string for the given key.
///
/// Convenience free function that delegates to `Localization.shared.string(forKey:)`.
@MainActor
public func t(_ key: String) -> String {
    Localization.shared.string(forKey: key)
}

/// Returns the localized string for the given key with `%@` placeholders replaced.
///
/// Convenience free function that delegates to `Localization.shared.string(forKey:_:)`.
@MainActor
public func t(_ key: String, _ arguments: String...) -> String {
    var result = Localization.shared.string(forKey: key)
    for argument in arguments {
        if let range = result.range(of: "%@") {
            result.replaceSubrange(range, with: argument)
        }
    }
    return result
}
