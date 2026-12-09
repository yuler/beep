import Foundation

struct DeviceAuthorizationResponse: Decodable {
    let deviceCode: String
    let userCode: String
    let verificationUri: String
    let verificationUriComplete: String
    let expiresIn: Int
    let interval: Int

    enum CodingKeys: String, CodingKey {
        case deviceCode = "device_code"
        case userCode = "user_code"
        case verificationUri = "verification_uri"
        case verificationUriComplete = "verification_uri_complete"
        case expiresIn = "expires_in"
        case interval
    }
}

struct TokenPollResponse: Decodable {
    let accessToken: String?
    let tokenType: String?
    let channelId: String?
    let channelName: String?
    let kind: String?
    let error: String?
    let errorDescription: String?

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case tokenType = "token_type"
        case channelId = "channel_id"
        case channelName = "channel_name"
        case kind
        case error
        case errorDescription = "error_description"
    }
}

struct ChannelInfo: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let kind: String
    let status: String
    let lastSeenAt: String?
    let createdAt: String?
    let deviceTokenRegistered: Bool?
    let apnsEnvironment: String?
    let accountSlug: String?

    enum CodingKeys: String, CodingKey {
        case id, name, kind, status
        case lastSeenAt = "last_seen_at"
        case createdAt = "created_at"
        case deviceTokenRegistered = "device_token_registered"
        case apnsEnvironment = "apns_environment"
        case accountSlug = "account_slug"
    }
}

struct ChannelEnvelope: Decodable {
    let channel: ChannelInfo
}

struct InboxResponse: Decodable {
    let deliveries: [DeliveryItem]
}

struct DeliveryItem: Decodable, Identifiable, Hashable {
    let id: String
    let status: String
    let createdAt: String?
    let expiresAt: String?
    let event: String?
    let title: String?
    let body: String?
    let beepId: String?
    let url: String?

    enum CodingKeys: String, CodingKey {
        case id, status, event, title, body, url
        case createdAt = "created_at"
        case expiresAt = "expires_at"
        case beepId = "beep_id"
    }
}

enum NotificationPayloadMapper {
    static func title(from userInfo: [AnyHashable: Any]) -> String {
        if let aps = userInfo["aps"] as? [String: Any] {
            if let alert = aps["alert"] as? [String: Any], let title = alert["title"] as? String {
                return title
            }
            if let alert = aps["alert"] as? String {
                return alert
            }
        }
        if let data = userInfo["data"] as? [String: Any], let title = data["title"] as? String {
            return title
        }
        return "Beep"
    }

    static func body(from userInfo: [AnyHashable: Any]) -> String {
        if let aps = userInfo["aps"] as? [String: Any] {
            if let alert = aps["alert"] as? [String: Any], let body = alert["body"] as? String {
                return body
            }
        }
        return ""
    }

    static func openURL(from userInfo: [AnyHashable: Any], apiBase: URL) -> URL? {
        let data = userInfo["data"] as? [String: Any]
        let raw = (data?["url"] as? String) ?? (userInfo["url"] as? String)
        guard let raw, !raw.isEmpty else { return nil }
        if let absolute = URL(string: raw), absolute.scheme != nil {
            return absolute
        }
        return URL(string: raw, relativeTo: apiBase)?.absoluteURL
    }
}
