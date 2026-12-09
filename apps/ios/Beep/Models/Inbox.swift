import Foundation

/// Read and deleted state kept on this device only. Deliveries created before
/// `pairedAt` count as read, so a fresh pairing does not start with a wall of unread.
struct LocalInboxState: Codable, Equatable, Sendable {
    var pairedAt: Date
    var readIDs: Set<String> = []
    var deletedIDs: Set<String> = []

    func isUnread(_ item: DeliveryItem) -> Bool {
        guard !readIDs.contains(item.id) else { return false }
        guard let created = item.createdDate else { return false }
        return created > pairedAt
    }

    /// Drops ids the server no longer returns. The inbox is newest-first, so an id
    /// that fell out of the window never comes back.
    mutating func prune(keeping ids: Set<String>) {
        readIDs.formIntersection(ids)
        deletedIDs.formIntersection(ids)
    }
}

enum LocalInboxStore {
    private static let key = "beep.inbox.local"

    static func load() -> LocalInboxState? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(LocalInboxState.self, from: data)
    }

    static func save(_ state: LocalInboxState) {
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}

struct InboxEntry: Identifiable, Hashable, Sendable {
    let item: DeliveryItem
    let groupID: String
    let isUnread: Bool

    var id: String { item.id }

    /// Delivery titles equal the beep title, so rows lead with the body.
    var text: String {
        if let body = item.body, !body.isEmpty { return body }
        return item.title ?? "Beep"
    }
}

struct BeepGroup: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let entries: [InboxEntry]

    var unreadCount: Int { entries.filter(\.isUnread).count }
}

enum InboxFilter: Hashable, Sendable {
    case all
    case unread
    case beep(String)
}

enum Inbox {
    /// Group for deliveries without a beep (e.g. `channel.test`).
    static let testGroupID = "_test"
    static let cardLimit = 3

    static func entries(_ deliveries: [DeliveryItem], state: LocalInboxState?) -> [InboxEntry] {
        deliveries
            .filter { !(state?.deletedIDs.contains($0.id) ?? false) }
            .sorted { ($0.createdDate ?? .distantPast) > ($1.createdDate ?? .distantPast) }
            .map { item in
                InboxEntry(
                    item: item,
                    groupID: item.beepId ?? testGroupID,
                    isUnread: state?.isUnread(item) ?? false
                )
            }
    }

    /// Groups newest-first; each group is named after its latest delivery's title.
    static func groups(_ entries: [InboxEntry], testGroupName: String) -> [BeepGroup] {
        var order: [String] = []
        var buckets: [String: [InboxEntry]] = [:]
        for entry in entries {
            if buckets[entry.groupID] == nil { order.append(entry.groupID) }
            buckets[entry.groupID, default: []].append(entry)
        }
        return order.map { id in
            let members = buckets[id] ?? []
            let name = id == testGroupID ? testGroupName : (members.first?.item.title ?? "Beep")
            return BeepGroup(id: id, name: name, entries: members)
        }
    }

    static func search(_ entries: [InboxEntry], query: String) -> [InboxEntry] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return entries }
        return entries.filter { entry in
            [entry.item.title, entry.item.body].contains { $0?.localizedCaseInsensitiveContains(q) ?? false }
        }
    }
}
