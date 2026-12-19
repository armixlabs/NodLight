import Foundation

enum AppLanguage {
    // Deliberately ignore lower-priority fallback languages.
    static func select(_ preferences: [String]) -> String {
        guard let first = preferences.first else { return "en" }
        let base = first.lowercased().prefix { $0 != "-" && $0 != "_" }
        return base == "de" ? "de" : "en"
    }

    static func resolve(_ choice: String, _ preferences: [String]) -> String {
        switch choice {
        case "de", "en": return choice
        default: return select(preferences)
        }
    }
    static var code: String {
        resolve(UserDefaults.standard.string(forKey: "language") ?? "auto", Locale.preferredLanguages)
    }
    static var locale: Locale { Locale(identifier: code) }
}

func L(_ german: String, _ english: String) -> String {
    AppLanguage.code == "de" ? german : english
}
