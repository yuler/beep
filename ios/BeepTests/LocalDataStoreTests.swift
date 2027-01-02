import XCTest
@testable import Beep

@MainActor
final class LocalDataStoreTests: XCTestCase {
    override func tearDown() {
        LocalInboxStore.clear()
        super.tearDown()
    }
    private func makeDelivery(
        id: String,
        status: String = "sent",
        title: String? = "Alert",
        body: String? = "Body",
        createdAt: String = "2026-12-15T10:00:00Z"
    ) -> DeliveryItem {
        DeliveryItem(
            id: id,
            status: status,
            createdAt: createdAt,
            expiresAt: nil,
            event: "beep.fired",
            title: title,
            body: body,
            beepId: "beep-1",
            url: nil
        )
    }

    private func makeChannel(id: String = "ch-1", name: String = "iPhone", email: String? = "yule@example.com") -> ChannelInfo {
        ChannelInfo(
            id: id,
            name: name,
            kind: "ios",
            status: "active",
            lastSeenAt: "2026-12-15T10:00:00Z",
            createdAt: "2026-12-01T10:00:00Z",
            deviceTokenRegistered: true,
            apnsEnvironment: "production",
            accountSlug: "yule",
            email: email
        )
    }

    func testUpsertMergesNewItemsAndArchivesOlderOnes() {
        let store = LocalDataStore(inMemory: true)

        let firstBatch = [
            makeDelivery(id: "d1", title: "Old 1", createdAt: "2026-12-14T10:00:00Z"),
            makeDelivery(id: "d2", status: "pending", title: "Mid", createdAt: "2026-12-15T09:00:00Z"),
        ]
        let afterFirst = store.upsertDeliveries(firstBatch)
        XCTAssertEqual(Set(afterFirst.map(\.id)), ["d1", "d2"])

        // Second fetch drops d1 (fell off server window), updates d2, and adds d3.
        let secondBatch = [
            makeDelivery(id: "d2", status: "sent", title: "Mid Updated", createdAt: "2026-12-15T09:00:00Z"),
            makeDelivery(id: "d3", title: "New", createdAt: "2026-12-15T10:00:00Z"),
        ]
        let afterSecond = store.upsertDeliveries(secondBatch)
        XCTAssertEqual(Set(afterSecond.map(\.id)), ["d1", "d2", "d3"])

        let updated = afterSecond.first { $0.id == "d2" }
        XCTAssertEqual(updated?.status, "sent")
        XCTAssertEqual(updated?.title, "Mid Updated")
    }

    func testSaveChannelReplacesPreviousChannelAndClearWipesAll() {
        let store = LocalDataStore(inMemory: true)
        store.upsertDeliveries([makeDelivery(id: "d1")])
        store.saveChannel(makeChannel(id: "ch-1", name: "Phone A", email: "a@example.com"))
        XCTAssertEqual(store.loadChannel()?.email, "a@example.com")

        store.saveChannel(makeChannel(id: "ch-2", name: "Phone B", email: "b@example.com"))
        XCTAssertEqual(store.loadChannel()?.id, "ch-2")
        XCTAssertEqual(store.loadChannel()?.email, "b@example.com")

        store.clear()
        XCTAssertTrue(store.loadDeliveries().isEmpty)
        XCTAssertNil(store.loadChannel())
    }

    func testLegacyArchiveRequiresMatchingIdentity() throws {
        final class MemoryTokenStore: TokenStore {
            var token: String?
            init(_ token: String?) { self.token = token }
            func loadToken() -> String? { token }
            @discardableResult
            func saveToken(_ token: String) -> Bool {
                self.token = token
                return true
            }
            func deleteToken() { token = nil }
        }

        let dataStore = LocalDataStore(inMemory: true)
        dataStore.saveChannel(makeChannel(id: "ch-1", email: "alice@example.com"))
        dataStore.upsertDeliveries([makeDelivery(id: "d1", title: "Cached")])

        XCTAssertNil(try dataStore.openArchive(token: "tok-1"))
        XCTAssertTrue(dataStore.loadDeliveries().isEmpty)
        let info = makeChannel(id: "ch-1", email: "alice@example.com")
        let state = try dataStore.verify(info, token: "tok-1", pairedAt: nil)
        XCTAssertEqual(dataStore.loadDeliveries().map(\.id), ["d1"])
        var removed = state
        removed.deletedIDs.insert("d1")
        try dataStore.persist(removed, ids: ["d1"], purge: true)
        XCTAssertTrue(dataStore.loadDeliveries().isEmpty)

        let other = LocalDataStore(inMemory: true)
        other.saveChannel(info)
        other.upsertDeliveries([makeDelivery(id: "hidden")])
        _ = try other.verify(makeChannel(id: "ch-2"), token: "tok-2", pairedAt: nil)
        XCTAssertTrue(other.loadDeliveries().isEmpty)

        let emptyStore = LocalDataStore(inMemory: true)
        let cold = AppSession(store: MemoryTokenStore("tok-2"), dataStore: emptyStore)
        XCTAssertTrue(cold.deliveries.isEmpty)
        XCTAssertEqual(cold.inboxLoadState, .loading)
    }

    func testMutedArchiveKeepsSourceAndBadgeAcrossPagingAndDelta() async throws {
        let store = LocalDataStore(inMemory: true)
        let state = try store.verify(makeChannel(), token: "test", pairedAt: .distantPast)
        let rows = (0..<120).map { index -> DeliveryItem in
            var row = makeDelivery(id: String(index), status: "muted")
            row.sourceType = "Beeper"
            row.sourceId = "system"
            row.sourceName = "System"
            return row
        }
        let cursor = InboxCursor(before: nil, after: "first")
        try store.commit(rows, cursor: cursor)
        XCTAssertEqual(try store.firstPage().count, 50)
        XCTAssertEqual(try store.loadCursor(), cursor)

        let inbox = InboxStore()
        inbox.rebuild(try await store.remainingArchive(), state: state)
        XCTAssertEqual(inbox.groups.first?.name, "System")
        XCTAssertEqual(inbox.unreadCount, 120)
        XCTAssertEqual(inbox.badgeCount, 0)

        try store.commit([makeDelivery(id: "new")], cursor: InboxCursor(after: "second"))
        inbox.rebuild(try store.readArchive(), state: state)
        XCTAssertEqual(inbox.badgeCount, 1)
        XCTAssertEqual(inbox.unreadCount, 121)
        XCTAssertEqual(try store.loadCursor().after, "second")
    }
}
