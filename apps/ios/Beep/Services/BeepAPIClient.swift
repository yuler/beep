import Foundation

enum BeepAPIError: LocalizedError {
    case invalidURL
    case http(Int, String?)
    case decoding
    case message(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .http(let code, let body): return "HTTP \(code): \(body ?? "")"
        case .decoding: return "Failed to decode response"
        case .message(let msg): return msg
        }
    }
}

actor BeepAPIClient {
    var baseURL: URL

    init(baseURL: URL = AppConfig.apiRoot) {
        self.baseURL = baseURL
    }

    func updateBaseURL(_ url: URL) {
        baseURL = url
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
        return try await send(request)
    }

    func registerDeviceToken(
        channelToken: String,
        deviceToken: String,
        environment: String,
        appVersion: String,
        systemVersion: String,
        channelName: String?
    ) async throws -> ChannelInfo {
        var body: [String: Any] = [
            "device_token": deviceToken,
            "apns_environment": environment,
            "app_version": appVersion,
            "system_version": systemVersion,
        ]
        if let channelName { body["channel_name"] = channelName }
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

    func fetchInbox(channelToken: String, limit: Int = 50) async throws -> [DeliveryItem] {
        let request = try makeRequest(path: "channels/ios/inbox?limit=\(limit)", method: "GET", authToken: channelToken)
        let response: InboxResponse = try await send(request)
        return response.deliveries
    }

    func disconnect(channelToken: String) async throws {
        let request = try makeRequest(path: "channels/ios/connection", method: "DELETE", authToken: channelToken)
        _ = try await sendRaw(request)
    }

    private func makeRequest(path: String, method: String, authToken: String?) throws -> URLRequest {
        guard let url = URL(string: path, relativeTo: baseURL)?.absoluteURL else {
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
        let (data, response) = try await sendRaw(request)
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
            // Device-flow pending is expected on token poll.
            if http.statusCode == 400,
               let token = try? JSONDecoder().decode(TokenPollResponse.self, from: data),
               token.error == "authorization_pending" || token.error == "slow_down" {
                return (data, http)
            }
            throw BeepAPIError.http(http.statusCode, body)
        }
        return (data, http)
    }
}
