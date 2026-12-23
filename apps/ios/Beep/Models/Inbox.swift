import Foundation

/// Read, unread, and deleted state kept on this device only. Deliveries created before
/// `pairedAt` count as read unless explicitly marked unread.
struct LocalInboxState: Codable, Equatable, Sendable {
    var pairedAt: Date
    var readIDs: Set<String> = []
    var unreadIDs: Set<String> = []
    var deletedIDs: Set<String> = []

    init(
        pairedAt: Date,
        readIDs: Set<String> = [],
        unreadIDs: Set<String> = [],
        deletedIDs: Set<String> = []
    ) {
        self.pairedAt = pairedAt
        self.readIDs = readIDs
        self.unreadIDs = unreadIDs
        self.deletedIDs = deletedIDs
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        pairedAt = try container.decode(Date.self, forKey: .pairedAt)
        readIDs = try container.decodeIfPresent(Set<String>.self, forKey: .readIDs) ?? []
        unreadIDs = try container.decodeIfPresent(Set<String>.self, forKey: .unreadIDs) ?? []
        deletedIDs = try container.decodeIfPresent(Set<String>.self, forKey: .deletedIDs) ?? []
    }

    func isUnread(_ item: DeliveryItem) -> Bool {
        if unreadIDs.contains(item.id) { return true }
        if readIDs.contains(item.id) { return false }
        guard let created = item.createdDate else { return false }
        return created > pairedAt
    }

    mutating func markRead(_ ids: Set<String>) {
        readIDs.formUnion(ids)
        unreadIDs.subtract(ids)
    }

    mutating func markUnread(_ ids: Set<String>) {
        unreadIDs.formUnion(ids)
        readIDs.subtract(ids)
    }

    /// Drops ids the server no longer returns. The inbox is newest-first, so an id
    /// that fell out of the window never comes back.
    mutating func prune(keeping ids: Set<String>) {
        readIDs.formIntersection(ids)
        unreadIDs.formIntersection(ids)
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

    var displayTitle: String {
        let raw = item.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? "Beep" : raw
    }

    var displayBody: String? {
        let raw = item.body?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? nil : raw
    }

    /// Rich detail body: raw Markdown when available, falling back to plaintext body.
    var detailBody: String? {
        let markdown = item.bodyMarkdown?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !markdown.isEmpty { return markdown }
        return displayBody
    }

    /// Fallback single text representation (body if present, otherwise title).
    var text: String {
        displayBody ?? displayTitle
    }
}

struct BeepGroup: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let entries: [InboxEntry]

    var unreadCount: Int { entries.filter(\.isUnread).count }
}

enum TimeSection: String, Identifiable, Hashable, Sendable {
    case today
    case earlier

    var id: String { rawValue }
}

struct TimeSectionGroup: Identifiable, Hashable, Sendable {
    let section: TimeSection
    let entries: [InboxEntry]

    var id: TimeSection { section }
    var unreadCount: Int { entries.filter(\.isUnread).count }
}

enum InboxFilter: Hashable, Sendable {
    case all
    case unread
    case beep(String)
}

enum Inbox {
    /// Reserved for explicit test events.
    static let testGroupID = "_test"

    static func entries(_ deliveries: [DeliveryItem], state: LocalInboxState?) -> [InboxEntry] {
        deliveries
            .filter { !(state?.deletedIDs.contains($0.id) ?? false) }
            .sorted {
                let left = $0.createdDate ?? .distantPast
                let right = $1.createdDate ?? .distantPast
                return left == right ? $0.id > $1.id : left > right
            }
            .map { item in
                InboxEntry(
                    item: item,
                    groupID: item.groupID,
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
            let source = members.first?.item.sourceName ?? members.first?.displayTitle ?? "Beep"
            let name = id == testGroupID ? testGroupName : source
            return BeepGroup(id: id, name: name, entries: members)
        }
    }

    /// Chronological grouping into Today and Earlier sections (preserving newest-first order).
    static func timeSections(
        _ entries: [InboxEntry],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [TimeSectionGroup] {
        var today: [InboxEntry] = []
        var earlier: [InboxEntry] = []
        for entry in entries {
            if let date = entry.item.createdDate, calendar.isDate(date, inSameDayAs: now) {
                today.append(entry)
            } else {
                earlier.append(entry)
            }
        }
        var result: [TimeSectionGroup] = []
        if !today.isEmpty { result.append(TimeSectionGroup(section: .today, entries: today)) }
        if !earlier.isEmpty { result.append(TimeSectionGroup(section: .earlier, entries: earlier)) }
        return result
    }

    static func search(_ entries: [InboxEntry], query: String) -> [InboxEntry] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return entries }
        return entries.filter { entry in
            [entry.item.title, entry.item.body].contains { $0?.localizedCaseInsensitiveContains(q) ?? false }
        }
    }
}
