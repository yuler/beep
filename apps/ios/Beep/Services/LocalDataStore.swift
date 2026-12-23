import Foundation
import SwiftData

@Model
final class StoredDelivery {
    @Attribute(.unique) var id: String
    var status: String
    var createdAt: String?
    var expiresAt: String?
    var event: String?
    var title: String?
    var body: String?
    var bodyMarkdown: String?
    var sourceType: String?
    var sourceId: String?
    var sourceName: String?
    var beepId: String?
    var url: String?

    init(from item: DeliveryItem) {
        self.id = item.id
        self.status = item.status
        self.createdAt = item.createdAt
        self.expiresAt = item.expiresAt
        self.event = item.event
        self.title = item.title
        self.body = item.body
        self.bodyMarkdown = item.bodyMarkdown
        sourceType = item.sourceType
        sourceId = item.sourceId
        sourceName = item.sourceName
        self.beepId = item.beepId
        self.url = item.url
    }

    func update(from item: DeliveryItem) {
        status = item.status
        createdAt = item.createdAt
        expiresAt = item.expiresAt
        event = item.event
        title = item.title
        body = item.body
        bodyMarkdown = item.bodyMarkdown
        sourceType = item.sourceType
        sourceId = item.sourceId
        sourceName = item.sourceName
        beepId = item.beepId
        url = item.url
    }

    var asDeliveryItem: DeliveryItem {
        var item = DeliveryItem(
            id: id,
            status: status,
            createdAt: createdAt,
            expiresAt: expiresAt,
            event: event,
            title: title,
            body: body,
            bodyMarkdown: bodyMarkdown,
            beepId: beepId,
            url: url
        )
        item.sourceType = sourceType
        item.sourceId = sourceId
        item.sourceName = sourceName
        return item
    }
}

@Model
final class StoredChannel {
    @Attribute(.unique) var id: String
    var name: String
    var kind: String
    var status: String
    var lastSeenAt: String?
    var createdAt: String?
    var deviceTokenRegistered: Bool?
    var apnsEnvironment: String?
    var accountSlug: String?
    var email: String?

    init(from info: ChannelInfo) {
        self.id = info.id
        self.name = info.name
        self.kind = info.kind
        self.status = info.status
        self.lastSeenAt = info.lastSeenAt
        self.createdAt = info.createdAt
        self.deviceTokenRegistered = info.deviceTokenRegistered
        self.apnsEnvironment = info.apnsEnvironment
        self.accountSlug = info.accountSlug
        self.email = info.email
    }

    func update(from info: ChannelInfo) {
        name = info.name
        kind = info.kind
        status = info.status
        lastSeenAt = info.lastSeenAt
        createdAt = info.createdAt
        deviceTokenRegistered = info.deviceTokenRegistered
        apnsEnvironment = info.apnsEnvironment
        accountSlug = info.accountSlug
        email = info.email
    }

    var asChannelInfo: ChannelInfo {
        ChannelInfo(
            id: id,
            name: name,
            kind: kind,
            status: status,
            lastSeenAt: lastSeenAt,
            createdAt: createdAt,
            deviceTokenRegistered: deviceTokenRegistered,
            apnsEnvironment: apnsEnvironment,
            accountSlug: accountSlug,
            email: email
        )
    }
}

/// SwiftData-backed local archive for inbox deliveries and the paired channel snapshot.
/// Incoming server fetches upsert into the local store so older notifications stay available
/// beyond the server's sliding window.
@MainActor
final class LocalDataStore {
    private let container: ModelContainer
    let inMemory: Bool
    private(set) var persistent = true
    var archive: ModelContainer?

    init(inMemory: Bool = false) {
        self.inMemory = inMemory
        let schema = Self.schema
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        if let container = try? ModelContainer(for: schema, configurations: [config]) {
            self.container = container
        } else {
            persistent = false
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            self.container = try! ModelContainer(for: schema, configurations: [fallback])
        }
    }

    var legacy: ModelContext { container.mainContext }
    var context: ModelContext { (archive ?? container).mainContext }

    func loadDeliveries() -> [DeliveryItem] {
        (try? readArchive()) ?? []
    }

    func readArchive() throws -> [DeliveryItem] {
        try context.fetch(FetchDescriptor<StoredDelivery>()).map(\.asDeliveryItem)
    }

    /// Merges incoming deliveries into SwiftData (inserting new ones, updating existing ones)
    /// and returns the full archived list.
    @discardableResult
    func upsertDeliveries(_ items: [DeliveryItem]) -> [DeliveryItem] {
        try? commit(items, cursor: nil)
        return loadDeliveries()
    }

    func loadCursor() throws -> InboxCursor {
        let saved = try context.fetch(FetchDescriptor<StoredCursor>()).first
        return InboxCursor(before: saved?.before, after: saved?.after)
    }

    func commit(_ items: [DeliveryItem], cursor: InboxCursor?) throws {
        do {
            try merge(items)
            if let cursor {
                let saved = try context.fetch(FetchDescriptor<StoredCursor>()).first ?? StoredCursor()
                if saved.modelContext == nil { context.insert(saved) }
                saved.before = cursor.before
                saved.after = cursor.after
            }
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    func merge(_ items: [DeliveryItem]) throws {
        let ids = items.map(\.id)
        guard !ids.isEmpty else { return }
        let existing = try context.fetch(FetchDescriptor<StoredDelivery>(predicate: #Predicate { ids.contains($0.id) }))
        var byID = Dictionary(uniqueKeysWithValues: existing.map { ($0.id, $0) })

        for item in items {
            if let record = byID[item.id] {
                record.update(from: item)
            } else {
                let record = StoredDelivery(from: item)
                context.insert(record)
                byID[item.id] = record
            }
        }
    }

    func loadChannel() -> ChannelInfo? {
        let records = (try? context.fetch(FetchDescriptor<StoredChannel>())) ?? []
        return records.first?.asChannelInfo
    }

    func saveChannel(_ info: ChannelInfo) {
        let existing = (try? context.fetch(FetchDescriptor<StoredChannel>())) ?? []
        var matched = false
        for record in existing {
            if record.id == info.id {
                record.update(from: info)
                matched = true
            } else {
                context.delete(record)
            }
        }
        if !matched {
            context.insert(StoredChannel(from: info))
        }
        try? context.save()
    }

    func clear() {
        try? context.delete(model: StoredMark.self)
        try? context.delete(model: StoredPairing.self)
        try? context.delete(model: StoredCursor.self)
        try? context.delete(model: StoredDelivery.self)
        try? context.delete(model: StoredChannel.self)
        try? context.save()
    }
}
