import Foundation
import Observation
import SwiftData

/// The list renders pages. Search, group counts and selection use the whole indexed archive.
@MainActor @Observable
final class InboxStore {
    static let pageSize = 50
    private(set) var entries: [InboxEntry] = []
    private(set) var groups: [BeepGroup] = []
    private(set) var badgeCount = 0
    private(set) var unreadCount = 0
    private(set) var entriesByID: [String: InboxEntry] = [:]
    private(set) var groupsByID: [String: BeepGroup] = [:]
    private(set) var matches: [InboxEntry] = []
    private(set) var limit = pageSize
    var query = "" { didSet { reset() } }
    var filter: InboxFilter = .all {
        didSet {
            if beepID != nil { beepID = nil } else { reset() }
        }
    }
    var beepID: String? { didSet { reset() } }
    var matchedUnread: Int { matches.count(where: { $0.isUnread }) }

    var page: [InboxEntry] { Array(matches.prefix(limit)) }
    var hasMore: Bool { limit < matches.count }

    func more() { limit += Self.pageSize }

    private func reset() {
        limit = Self.pageSize
        search()
    }

    private func search() {
        let scope: [InboxEntry]
        switch filter {
        case .all: scope = entries
        case .unread: scope = entries.filter(\.isUnread)
        case .beep(let id):
            let members = groupsByID[id]?.entries ?? []
            if let beepID { scope = members.filter { $0.item.beepId == beepID } }
            else { scope = members }
        }
        matches = Inbox.search(scope, query: query)
    }

    func rebuild(_ items: [DeliveryItem], state: LocalInboxState?) {
        entries = Inbox.entries(items, state: state)
        entriesByID = Dictionary(uniqueKeysWithValues: entries.map { ($0.id, $0) })
        badgeCount = entries.count { $0.isUnread && $0.item.status != "muted" }
        unreadCount = entries.count(where: { $0.isUnread })
        groups = Inbox.groups(entries, testGroupName: L("Test notifications"))
        groupsByID = Dictionary(uniqueKeysWithValues: groups.map { ($0.id, $0) })
        if let beepID, case .beep(let id) = filter,
           groupsByID[id]?.entries.contains(where: { $0.item.beepId == beepID }) != true {
            self.beepID = nil
        } else {
            search()
        }
    }
}

extension LocalDataStore {
    func firstPage() throws -> [DeliveryItem] {
        var request = FetchDescriptor<StoredDelivery>(sortBy: [
            SortDescriptor(\.createdAt, order: .reverse), SortDescriptor(\.id, order: .reverse)
        ])
        request.fetchLimit = InboxStore.pageSize
        return try context.fetch(request).map(\.asDeliveryItem)
    }

    func remainingArchive() async throws -> [DeliveryItem] {
        guard let archive else { throw ArchiveError.unavailable }
        return try await Task.detached(priority: .utility) {
            let reader = ModelContext(archive)
            return try reader.fetch(FetchDescriptor<StoredDelivery>()).map(\.asDeliveryItem)
        }.value
    }
}
