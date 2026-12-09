import Foundation

enum AppConfig {
    static let defaultAPIBaseURL = URL(string: "https://beep.yuler.cc")!
    private static let baseURLKey = "beep.apiBaseURL"

    static var apiBaseURL: URL {
        get {
            if let raw = UserDefaults.standard.string(forKey: baseURLKey), !raw.isEmpty, let url = URL(string: raw) {
                return url
            }
            return defaultAPIBaseURL
        }
        set {
            UserDefaults.standard.set(newValue.absoluteString, forKey: baseURLKey)
        }
    }

    static var apiRoot: URL {
        // Production Mode B: same-origin /api/v1
        apiBaseURL.appendingPathComponent("api/v1")
    }

    /// Server shown in the UI, e.g. "beep.yuler.cc" or "core.localhost:3000".
    static var displayHost: String {
        let url = apiBaseURL
        guard let host = url.host() else { return url.absoluteString }
        if let port = url.port { return "\(host):\(port)" }
        return host
    }

    static var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    }
}
