import Foundation

/// App language. Keys are the English text; each language has a JSON table in Resources/l10n.
/// A missing entry falls back to English, so an untranslated string never shows as a key.
public enum L10n {
    /// Languages with a table, in the order the App Store lists them.
    public static let supported = ["en", "de", "fr", "es", "ru", "ja", "ko", "zh-Hans"]

    nonisolated(unsafe) public private(set) static var language = "en"
    nonisolated(unsafe) private static var table: [String: String] = [:]

    /// Picks the first supported language from the given preference list (e.g. Bundle.main.preferredLocalizations).
    public static func use(preferred: [String]) {
        let code = preferred.lazy.compactMap(match).first ?? "en"
        language = code
        table = load(code)
    }

    /// Maps "de-AT" to "de", "zh-Hans-SG" to "zh-Hans"; nil when the language is not supported.
    public static func match(_ identifier: String) -> String? {
        let id = identifier.replacingOccurrences(of: "_", with: "-")
        if id.hasPrefix("zh") {
            return (id.contains("Hans") || id == "zh" || id.hasSuffix("-CN") || id.hasSuffix("-SG")) ? "zh-Hans" : nil
        }
        let base = String(id.prefix { $0 != "-" })
        return supported.contains(base) ? base : nil
    }

    /// The table for one language. English has a table only for plural forms.
    public static func load(_ code: String) -> [String: String] {
        guard let url = Bundle.module.url(forResource: code, withExtension: "json", subdirectory: "l10n"),
              let data = try? Data(contentsOf: url),
              let dict = try? JSONDecoder().decode([String: String].self, from: data) else { return [:] }
        return dict
    }

    public static func text(_ key: String) -> String {
        table[key] ?? key
    }

    public static func format(_ key: String, _ args: [CVarArg]) -> String {
        String(format: text(key), locale: Locale(identifier: language), arguments: args)
    }

    /// Plural forms: a table may hold "key#one", "key#few", "key#many" next to "key" (other).
    public static func plural(_ key: String, _ n: Int) -> String {
        let form = table["\(key)#\(category(n))"] ?? table[key] ?? key
        return String(format: form, locale: Locale(identifier: language), n)
    }

    /// CLDR plural category for integers, for the supported languages.
    public static func category(_ n: Int, language lang: String? = nil) -> String {
        let l = lang ?? language
        let n = abs(n)
        switch l {
        case "ru":
            if n % 10 == 1 && n % 100 != 11 { return "one" }
            if (2...4).contains(n % 10) && !(12...14).contains(n % 100) { return "few" }
            return "many"
        case "fr":
            return n <= 1 ? "one" : "other"
        case "ja", "ko", "zh-Hans":
            return "other"
        default:
            return n == 1 ? "one" : "other"
        }
    }

    /// For tests: switch language without touching the user's preferences.
    public static func set(_ code: String) {
        language = supported.contains(code) ? code : "en"
        table = load(language)
    }
}

/// Translates a UI or content string. Thai text and romanization pass through unchanged.
public func tr(_ key: String) -> String { L10n.text(key) }

/// Translates a format string, e.g. tr("Lesson %ld · %ld min", id, minutes).
public func tr(_ key: String, _ args: CVarArg...) -> String { L10n.format(key, args) }

/// Translates a count with the right plural form, e.g. trp("%ld words due", 3).
public func trp(_ key: String, _ n: Int) -> String { L10n.plural(key, n) }
