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
}
