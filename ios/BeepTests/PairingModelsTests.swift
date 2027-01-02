import XCTest
@testable import Beep

final class PairingModelsTests: XCTestCase {
    func testDeviceAuthorizationDecoding() throws {
        let json = """
        {
          "device_code": "dev123",
          "user_code": "ABCD-EFGH",
          "verification_uri": "https://beep.yuler.cc/device/channel",
          "verification_uri_complete": "https://beep.yuler.cc/device/channel?code=ABCD-EFGH",
          "expires_in": 900,
          "interval": 5
        }
        """.data(using: .utf8)!
        let decoded = try JSONDecoder().decode(DeviceAuthorizationResponse.self, from: json)
        XCTAssertEqual(decoded.userCode, "ABCD-EFGH")
        XCTAssertEqual(decoded.interval, 5)
        XCTAssertTrue(decoded.verificationUriComplete.contains("ABCD-EFGH"))
    }

    func testTokenPollPending() throws {
        let json = """
        {"error":"authorization_pending","error_description":"still waiting"}
        """.data(using: .utf8)!
        let decoded = try JSONDecoder().decode(TokenPollResponse.self, from: json)
        XCTAssertEqual(decoded.error, "authorization_pending")
        XCTAssertNil(decoded.accessToken)
    }

    func testPollDecodesTerminalErrorsAndBacksOff() throws {
        for code in ["access_denied", "expired_token", "invalid_grant", "slow_down"] {
            let data = try JSONSerialization.data(withJSONObject: ["error": code])
            let result = try PairingService.decode(data, status: code == "slow_down" ? 429 : 400)
            XCTAssertEqual(result.error, code)
        }
        var service = PairingService()
        service.slowDown()
        XCTAssertEqual(service.delay, 10)
        service.start(interval: 5)
        XCTAssertEqual(service.delay, 5)
    }
}
