import Foundation

struct PairingService {
    private(set) var delay = 5

    mutating func start(interval: Int) { delay = max(interval, 5) }
    mutating func slowDown() { delay = min(delay + 5, 60) }

    static func decode(_ data: Data, status: Int) throws -> TokenPollResponse {
        guard status == 200 || status == 400 || status == 429 else {
            throw BeepAPIError.http(status, nil)
        }
        let response = try JSONDecoder().decode(TokenPollResponse.self, from: data)
        guard status == 200 ? response.accessToken != nil : response.error != nil else {
            throw BeepAPIError.decoding
        }
        return response
    }
}
