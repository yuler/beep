import Combine
import UIKit

enum AppThemeMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }

    var userInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }
}

@MainActor
final class AppearanceManager: ObservableObject {
    static let shared = AppearanceManager()
    private let key = "beep.theme"
    @Published var mode: AppThemeMode {
        didSet { UserDefaults.standard.set(mode.rawValue, forKey: key) }
    }

    var userInterfaceStyle: UIUserInterfaceStyle { mode.userInterfaceStyle }

    init() {
        let raw = UserDefaults.standard.string(forKey: key) ?? AppThemeMode.system.rawValue
        mode = AppThemeMode(rawValue: raw) ?? .system
    }
}
