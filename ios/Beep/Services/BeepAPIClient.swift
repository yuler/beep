import Foundation

enum BeepAPIError: LocalizedError, Sendable {
    case invalidURL
    case http(Int, String?)
    case decoding
    case message(String)

    var isUnauthorized: Bool {
        if case .http(401, _) = self { return true }
        return false
    }

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .http(let code, let body): return "HTTP \(code): \(body ?? "")"
        case .decoding: return "Failed to decode response"
        case .message(let msg): return msg
        }
    }
}

struct BeepAPIClient: Sendable {
    let baseURL: URL

    init(baseURL: URL = AppConfig.apiRoot) {
        self.baseURL = baseURL
    }

    func createAuthorization(channelName: String) async throws -> DeviceAuthorizationResponse {
        var request = try makeRequest(path: "channels/ios/authorizations", method: "POST", authToken: nil)
        request.httpBody = try JSONSerialization.data(withJSONObject: ["channel_name": channelName])
        return try await send(request)
    }

    func pollToken(deviceCode: String) async throws -> TokenPollResponse {
        var request = try makeRequest(path: "channels/ios/authorizations/token", method: "POST", authToken: nil)
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "grant_type": "urn:ietf:params:oauth:grant-type:device_code",
            "device_code": deviceCode,
        ])
        let (data, response) = try await URLSession.shared.data(for: request)
        return try PairingService.decode(data, status: (response as? HTTPURLResponse)?.statusCode ?? -1)
    }

    func registerDeviceToken(
        channelToken: String,
        deviceToken: String,
        environment: String,
        appVersion: String,
        systemVersion: String
    ) async throws -> ChannelInfo {
        let body: [String: String] = [
            "device_token": deviceToken,
            "apns_environment": environment,
            "app_version": appVersion,
            "system_version": systemVersion,
        ]
        var request = try makeRequest(path: "channels/ios/device_token", method: "POST", authToken: channelToken)
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let envelope: ChannelEnvelope = try await send(request)
        return envelope.channel
    }

    func fetchMe(channelToken: String) async throws -> ChannelInfo {
        let request = try makeRequest(path: "channels/ios/me", method: "GET", authToken: channelToken)
        let envelope: ChannelEnvelope = try await send(request)
        return envelope.channel
    }

    func fetchInbox(channelToken: String, cursor: InboxCursor) async throws -> InboxResponse {
        let path = "channels/ios/inbox?limit=100" + cursor.query
        let request = try makeRequest(path: path, method: "GET", authToken: channelToken)
        return try await send(request)
    }

    func fetchMutes(channelToken: String) async throws -> [String: String] {
        struct Response: Decodable { let mutes: [String: String] }
        let request = try makeRequest(path: "channels/ios/mutes", method: "GET", authToken: channelToken)
        let result: Response = try await send(request)
        return result.mutes
    }

    func setMute(channelToken: String, source: String, expiry: String?) async throws {
        guard source.allSatisfy({ $0.isLetter || $0.isNumber || $0 == ":" }) else {
            throw BeepAPIError.invalidURL
        }
        var request = try makeRequest(path: "channels/ios/mutes/" + source,
                                      method: expiry == nil ? "DELETE" : "PATCH", authToken: channelToken)
        if let expiry { request.httpBody = try JSONEncoder().encode(["expires_at": expiry]) }
        try await sendRaw(request)
    }

    func sendTest(channelToken: String) async throws {
        let request = try makeRequest(path: "channels/ios/test", method: "POST", authToken: channelToken)
        try await sendRaw(request)
    }

    func disconnect(channelToken: String) async throws {
        let request = try makeRequest(path: "channels/ios/connection", method: "DELETE", authToken: channelToken)
        try await sendRaw(request)
    }

    private func makeRequest(path: String, method: String, authToken: String?) throws -> URLRequest {
        // Join by string so a base without a trailing slash keeps its last segment (`/api/v1`).
        var root = baseURL.absoluteString
        while root.hasSuffix("/") { root.removeLast() }
        guard let url = URL(string: "\(root)/\(path)") else {
            throw BeepAPIError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let authToken {
            request.setValue("Bearer \(authToken)", forHTTPHeaderField: "Authorization")
            request.setValue(authToken, forHTTPHeaderField: "X-Channel-Token")
        }
        return request
    }

    private func send<T: Decodable>(_ request: URLRequest) async throws -> T {
        let (data, _) = try await sendRaw(request)
        let decoder = JSONDecoder()
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            if let token = try? decoder.decode(TokenPollResponse.self, from: data), let err = token.error {
                throw BeepAPIError.message(token.errorDescription ?? err)
            }
            throw BeepAPIError.decoding
        }
    }

    @discardableResult
    private func sendRaw(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw BeepAPIError.http(-1, nil)
        }
        guard (200..<300).contains(http.statusCode) else {
            let body = String(data: data, encoding: .utf8)
            throw BeepAPIError.http(http.statusCode, body)
        }
        return (data, http)
    }
}
