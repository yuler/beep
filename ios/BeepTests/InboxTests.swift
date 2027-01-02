import XCTest
@testable import Beep

final class InboxTests: XCTestCase {
    private func makeDelivery(id: String, title: String?, body: String?, beepId: String? = "b1", createdAt: Date) -> DeliveryItem {
        let iso = createdAt.ISO8601Format()
        return DeliveryItem(
            id: id,
            status: "sent",
            createdAt: iso,
            expiresAt: nil,
            event: "beep.fired",
            title: title,
            body: body,
            beepId: beepId,
            url: nil
        )
    }

    func testTimeSectionsGroupsTodayAndEarlierNewestFirst() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 18, minute: 30))!
        let earlierToday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 12, minute: 0))!
        let yesterday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 18, minute: 0))!

        let items = [
            makeDelivery(id: "old", title: "Old", body: "Body old", createdAt: yesterday),
            makeDelivery(id: "new", title: "New", body: "Body new", createdAt: now),
            makeDelivery(id: "mid", title: "Mid", body: "Body mid", createdAt: earlierToday),
        ]
        let state = LocalInboxState(pairedAt: yesterday.addingTimeInterval(-60))
        let entries = Inbox.entries(items, state: state)
        let sections = Inbox.timeSections(entries, now: now, calendar: calendar)

        XCTAssertEqual(sections.map(\.section), [.today, .earlier])
        XCTAssertEqual(sections[0].entries.map(\.id), ["new", "mid"])
        XCTAssertEqual(sections[1].entries.map(\.id), ["old"])
    }

    func testMarkReadAndMarkUnreadToggle() {
        let pairedAt = Date(timeIntervalSince1970: 1_000)
        let beforePair = makeDelivery(id: "before", title: "Before", body: nil, createdAt: Date(timeIntervalSince1970: 500))
        let afterPair = makeDelivery(id: "after", title: "After", body: nil, createdAt: Date(timeIntervalSince1970: 2_000))

        var state = LocalInboxState(pairedAt: pairedAt)
        XCTAssertFalse(state.isUnread(beforePair))
        XCTAssertTrue(state.isUnread(afterPair))

        state.markUnread(["before"])
        XCTAssertTrue(state.isUnread(beforePair))

        state.markRead(["before", "after"])
        XCTAssertFalse(state.isUnread(beforePair))
        XCTAssertFalse(state.isUnread(afterPair))

        state.markUnread(["after"])
        XCTAssertTrue(state.isUnread(afterPair))
    }

    func testLegacyLocalInboxStateDecodingDefaultsUnreadIDs() throws {
        let json = """
        {"pairedAt": 1000, "readIDs": ["r1"], "deletedIDs": ["d1"]}
        """.data(using: .utf8)!
        let decoded = try JSONDecoder().decode(LocalInboxState.self, from: json)
        XCTAssertEqual(decoded.readIDs, ["r1"])
        XCTAssertEqual(decoded.deletedIDs, ["d1"])
        XCTAssertTrue(decoded.unreadIDs.isEmpty)
    }

    @MainActor
    func testPageDoesNotLimitSearchOrCounts() {
        let inbox = InboxStore()
        let items = (0..<1000).map { i in
            makeDelivery(id: String(i), title: "Item #\(i)", body: nil, createdAt: Date(timeIntervalSince1970: Double(i)))
        }
        inbox.rebuild(items, state: LocalInboxState(pairedAt: .distantPast))
        XCTAssertEqual(inbox.page.count, 50)
        XCTAssertEqual(inbox.unreadCount, 1000)
        inbox.more()
        XCTAssertEqual(inbox.page.count, 100)
        inbox.query = "Item #0"
        XCTAssertEqual(inbox.page.map(\.id), ["0"])
        XCTAssertEqual(inbox.limit, 50)
    }

    @MainActor
    func testIndexTenThousandDeliveries() {
        let store = InboxStore()
        let state = LocalInboxState(pairedAt: .distantPast)
        let items = (0..<10_000).map { index in
            makeDelivery(id: String(index), title: "Alert \(index)", body: "System report",
                         createdAt: Date(timeIntervalSince1970: Double(index))).indexed()
        }
        measure {
            store.rebuild(items, state: state)
            store.query = "Alert 1234"
            XCTAssertEqual(store.matches.count, 1)
            store.query = ""
        }
    }

    @MainActor
    func testSourceScopeIncludesDifferentBeepsAcrossPages() {
        let store = InboxStore()
        let items = (0..<123).map { index -> DeliveryItem in
            var item = makeDelivery(id: String(index), title: "Alert", body: nil,
                                    beepId: String(index), createdAt: Date())
            item.sourceType = "Beeper"
            item.sourceId = index < 120 ? "a" : "b"
            item.sourceName = "Same name"
            return item
        }
        var state = LocalInboxState(pairedAt: .distantPast)
        store.rebuild(items, state: state)
        store.filter = .beep("Beeper:a")
        store.query = "Alert"
        XCTAssertEqual(store.page.count, 50)
        XCTAssertEqual(store.matchedUnread, 120)
        state.markRead(Set(store.matches.map(\.id)))
        store.rebuild(items, state: state)
        XCTAssertEqual(store.unreadCount, 3)
        XCTAssertEqual(store.matchedUnread, 0)
    }

    @MainActor
    func testMutedHistoryRemainsUnreadWithoutBadgeEvenAfterUnmute() throws {
        let store = InboxStore()
        let json = #"{"id":"old","status":"muted","created_at":"2026-12-23T00:00:00Z"}"#
        let muted = try JSONDecoder().decode(DeliveryItem.self, from: Data(json.utf8))
        let new = makeDelivery(id: "new", title: "After unmute", body: nil, createdAt: Date())
        let state = LocalInboxState(pairedAt: .distantPast)
        store.rebuild([muted], state: state)
        XCTAssertEqual(store.unreadCount, 1)
        XCTAssertEqual(store.badgeCount, 0)
        store.rebuild([muted, new], state: state)
        XCTAssertEqual(store.unreadCount, 2)
        XCTAssertEqual(store.badgeCount, 1)
    }
}
