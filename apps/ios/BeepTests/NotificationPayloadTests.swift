import UserNotifications
import XCTest
@testable import Beep

final class NotificationPayloadTests: XCTestCase {
    func testMapsApsAlertDictionary() {
        let userInfo: [AnyHashable: Any] = [
            "aps": [
                "alert": [
                    "title": "Off work",
                    "body": "Time to go",
                ],
            ],
            "data": [
                "url": "/john/beeps/1",
            ],
        ]
        XCTAssertEqual(NotificationPayloadMapper.title(from: userInfo), "Off work")
        XCTAssertEqual(NotificationPayloadMapper.body(from: userInfo), "Time to go")
        let url = NotificationPayloadMapper.openURL(from: userInfo, apiBase: URL(string: "https://beep.yuler.cc")!)
        XCTAssertEqual(url?.absoluteString, "https://beep.yuler.cc/john/beeps/1")
    }

    func testAbsoluteURLPassthrough() {
        let userInfo: [AnyHashable: Any] = [
            "data": ["url": "https://example.com/x"],
        ]
        let url = NotificationPayloadMapper.openURL(from: userInfo, apiBase: URL(string: "https://beep.yuler.cc")!)
        XCTAssertEqual(url?.absoluteString, "https://example.com/x")
    }

    @MainActor
    func testDidReceiveCompletesOnMainThreadFromBackground() {
        let delegate = AppDelegate()
        let done = expectation(description: "didReceive completionHandler runs on main thread")

        DispatchQueue.global(qos: .userInitiated).async {
            delegate.handleDidReceive(userInfo: [:]) {
                XCTAssertTrue(Thread.isMainThread)
                done.fulfill()
            }
        }

        wait(for: [done], timeout: 2.0)
    }

    @MainActor
    func testWillPresentCompletesOnMainThreadFromBackground() {
        let delegate = AppDelegate()
        let done = expectation(description: "willPresent completionHandler runs on main thread")

        DispatchQueue.global(qos: .userInitiated).async {
            delegate.handleWillPresent { options in
                XCTAssertTrue(Thread.isMainThread)
                XCTAssertEqual(options, [.banner, .list, .sound])
                done.fulfill()
            }
        }

        wait(for: [done], timeout: 2.0)
    }
}
