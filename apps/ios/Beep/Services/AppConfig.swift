import Foundation

enum AppConfig {
    static let defaultAPIBaseURL = URL(string: "https://beep.yuler.cc")!
    private static let baseURLKey = "beep.apiBaseURL"
    private static let defaults = UserDefaults.standard

    static var apiBaseURL: URL {
        get {
            if let raw = defaults.string(forKey: baseURLKey), let url = URL(string: raw), !raw.isEmpty {
                return url
            }
            return defaultAPIBaseURL
        }
        set {
            defaults.set(newValue.absoluteString, forKey: baseURLKey)
        }
    }

    static var apiRoot: URL {
        // Production Mode B: same-origin /api/v1
        apiBaseURL.appendingPathComponent("api/v1")
    }
}
