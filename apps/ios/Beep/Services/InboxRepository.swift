import CryptoKit
import Foundation
import SwiftData

@Model
final class StoredPairing {
    var channelID: String
    var pairedAt: Date

    init(channelID: String, pairedAt: Date) {
        self.channelID = channelID
        self.pairedAt = pairedAt
    }
}

@Model
final class StoredMark {
    @Attribute(.unique) var id: String
    var read: Bool?
    var removed = false

    init(id: String) { self.id = id }
}

enum ArchiveError: Error { case unavailable, identityChanged }

extension LocalDataStore {
    static var schema: Schema {
        Schema([StoredDelivery.self, StoredChannel.self, StoredCursor.self, StoredPairing.self, StoredMark.self])
    }

    // A new token gets a new database. Never open an unrelated archive as a cache.
    func openArchive(token: String) throws -> LocalInboxState? {
        let identity = AppConfig.apiRoot.absoluteString + "|" + token
        let key = SHA256.hash(data: Data(identity.utf8)).map { String(format: "%02x", $0) }.joined()
        let config = ModelConfiguration("Inbox-" + key, schema: Self.schema, isStoredInMemoryOnly: inMemory)
        archive = try ModelContainer(for: Self.schema, configurations: [config])
        guard let owner = try context.fetch(FetchDescriptor<StoredPairing>()).first else { return nil }
        var state = LocalInboxState(pairedAt: owner.pairedAt)
        for mark in try context.fetch(FetchDescriptor<StoredMark>()) {
            if mark.removed { state.deletedIDs.insert(mark.id) }
            if let read = mark.read {
                if read { state.readIDs.insert(mark.id) } else { state.unreadIDs.insert(mark.id) }
            }
        }
        return state
    }

    // Only a matching server response can unlock the old, unscoped database.
    func verify(_ info: ChannelInfo, token: String, pairedAt: Date?) throws -> LocalInboxState {
        if archive == nil, let restored = try openArchive(token: token) {
            try verifyOwner(info.id)
            return restored
        }
        if let owner = try context.fetch(FetchDescriptor<StoredPairing>()).first {
            guard owner.channelID == info.id else { throw ArchiveError.identityChanged }
            throw ArchiveError.unavailable
        }
        guard persistent else { throw ArchiveError.unavailable }
        let snapshots = try legacy.fetch(FetchDescriptor<StoredChannel>())
        let matches = snapshots.count == 1 && snapshots.first?.id == info.id
        var state = LocalInboxState(pairedAt: pairedAt ?? Date())
        do {
            if matches {
                state = LocalInboxStore.load() ?? state
                let rows = try legacy.fetch(FetchDescriptor<StoredDelivery>())
                try merge(rows.filter { !state.deletedIDs.contains($0.id) }.map(\.asDeliveryItem))
                try writeMarks(state, ids: state.readIDs.union(state.unreadIDs).union(state.deletedIDs))
            }
            context.insert(StoredPairing(channelID: info.id, pairedAt: state.pairedAt))
            context.insert(StoredChannel(from: info))
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        if matches {
            do {
                try legacy.delete(model: StoredDelivery.self)
                try legacy.delete(model: StoredCursor.self)
                try legacy.delete(model: StoredChannel.self)
                try legacy.save()
                LocalInboxStore.clear()
            } catch { legacy.rollback() }
        }
        return state
    }

    func writeMarks(_ state: LocalInboxState, ids: Set<String>) throws {
        guard !ids.isEmpty else { return }
        let list = Array(ids)
        let rows = try context.fetch(FetchDescriptor<StoredMark>(predicate: #Predicate { list.contains($0.id) }))
        let marks = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0) })
        for id in ids {
            let mark = marks[id] ?? StoredMark(id: id)
            if marks[id] == nil { context.insert(mark) }
            mark.removed = state.deletedIDs.contains(id)
            mark.read = state.readIDs.contains(id) ? true : (state.unreadIDs.contains(id) ? false : nil)
        }
    }

    func persist(_ state: LocalInboxState, ids: Set<String>, purge: Bool = false) throws {
        do {
            try writeMarks(state, ids: ids)
            if purge {
                let list = Array(ids)
                try context.delete(model: StoredDelivery.self, where: #Predicate { list.contains($0.id) })
            }
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    func verifyOwner(_ id: String) throws {
        guard let owner = try context.fetch(FetchDescriptor<StoredPairing>()).first,
              owner.channelID == id else { throw ArchiveError.identityChanged }
    }

    func forgetArchive() {
        if archive != nil { clear() }
        archive = nil
    }
}
