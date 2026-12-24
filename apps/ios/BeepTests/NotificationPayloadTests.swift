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
    func testUnpairedAndMismatchedNotificationsAreIgnored() {
        final class InMemoryTokenStore: TokenStore {
            var token: String?
            func loadToken() -> String? { token }
            @discardableResult func saveToken(_ token: String) -> Bool { self.token = token; return true }
            func deleteToken() { token = nil }
        }

        let store = InMemoryTokenStore()
        let dataStore = LocalDataStore(inMemory: true)
        let session = AppSession(store: store, dataStore: dataStore)

        let userInfo: [AnyHashable: Any] = [
            "aps": [
                "alert": [
                    "title": "Deploy finished",
                    "body": "Check https://beep.yuler.cc/releases",
                ],
            ],
            "data": [
                "event": "beep.fired",
                "delivery_id": "del_123",
                "beep_id": "beep_456",
                "url": "/john/beeps/456",
            ],
        ]

        let fallback = NotificationPayloadMapper.fallbackItem(from: userInfo)
        XCTAssertEqual(fallback?.id, "del_123")
        XCTAssertEqual(fallback?.beepId, "beep_456")
        XCTAssertEqual(fallback?.title, "Deploy finished")
        XCTAssertEqual(fallback?.body, "Check https://beep.yuler.cc/releases")
        XCTAssertEqual(fallback?.url, "/john/beeps/456")

        session.handleNotificationOpen(deliveryID: "del_123", channelID: "a", fallbackItem: fallback)
        XCTAssertNil(session.activeDetail)

        store.token = "test"
        dataStore.saveChannel(ChannelInfo(id: "b", name: "B", kind: "ios", status: "active",
            lastSeenAt: nil, createdAt: nil, deviceTokenRegistered: true, apnsEnvironment: nil,
            accountSlug: nil, email: nil))
        let paired = AppSession(store: store, dataStore: dataStore)
        paired.handleNotificationOpen(deliveryID: "del_123", channelID: "a", fallbackItem: fallback)
        XCTAssertNil(paired.activeDetail)
        paired.forgetDevice()
        XCTAssertNil(store.token)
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

    func testRemindersUseLocalMorningAndReplaceByDelivery() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 23)))
        XCTAssertEqual(ReminderDelay.morning.interval(from: now, calendar: calendar), 36000)
        XCTAssertEqual(ReminderDelay.fifteen.interval(from: now), 900)
        XCTAssertEqual(ReminderDelay.identifier("a"), "beep.reminder.a")
        XCTAssertNotEqual(ReminderDelay.identifier("a"), ReminderDelay.identifier("b"))
    }
}
