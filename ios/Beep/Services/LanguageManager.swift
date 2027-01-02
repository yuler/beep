import Combine
import Foundation

enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system
    case en
    case zhHans = "zh-Hans"

    var id: String { rawValue }

    static let defaultsKey = "beep.language"

    static var current: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: defaultsKey) ?? "") ?? .system
    }

    /// Bundle that holds the strings for this language; `.system` follows iOS settings.
    var bundle: Bundle {
        guard self != .system,
              let path = Bundle.main.path(forResource: rawValue, ofType: "lproj"),
              let bundle = Bundle(path: path) else { return .main }
        return bundle
    }

    var locale: Locale {
        switch self {
        case .system: return .autoupdatingCurrent
        case .en: return Locale(identifier: "en")
        case .zhHans: return Locale(identifier: "zh-Hans")
        }
    }
}

/// Looks up a string in the language picked in Settings (`String(localized:)` ignores it).
func L(_ key: String) -> String {
    AppLanguage.current.bundle.localizedString(forKey: key, value: key, table: nil)
}

/// `L` with `String(format:)` arguments, e.g. `L("%d unread", 3)`.
func L(_ key: String, _ args: CVarArg...) -> String {
    String(format: L(key), locale: AppLanguage.current.locale, arguments: args)
}

@MainActor
final class LanguageManager: ObservableObject {
    static let shared = LanguageManager()
    @Published var language: AppLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: AppLanguage.defaultsKey) }
    }

    var locale: Locale { language.locale }

    init() {
        language = AppLanguage.current
    }
}
