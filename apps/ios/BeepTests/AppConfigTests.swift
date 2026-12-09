import XCTest
@testable import Beep

final class AppConfigTests: XCTestCase {
    func testDefaultAPIBase() {
        XCTAssertEqual(AppConfig.defaultAPIBaseURL.absoluteString, "https://beep.yuler.cc")
        XCTAssertTrue(AppConfig.apiRoot.absoluteString.hasSuffix("/api/v1") || AppConfig.apiRoot.absoluteString.hasSuffix("/api/v1/"))
    }
}
