import Foundation
import Network
import SwiftData

struct InboxCursor: Sendable, Equatable {
    var before: String?
    var after: String?

    var query: String {
        if let before { return "&before=" + before }
        if let after { return "&after=" + after }
        return ""
    }

    mutating func advance(_ page: InboxResponse) throws -> Bool {
        let initial = after == nil
        let history = initial || before != nil
        if before == nil {
            guard let next = page.after, !page.hasMore || next != after else { throw BeepAPIError.decoding }
            after = next
        }
        if history {
            guard !page.hasMore || (page.before != nil && page.before != before) else { throw BeepAPIError.decoding }
            before = page.before
        }
        // A delta pass closes the gap between the initial watermark and the last history page.
        return history || page.hasMore
    }
}

@Model
final class StoredCursor {
    var before: String?
    var after: String?

    init() {}
}

@MainActor
final class InboxSync {
    private let monitor = NWPathMonitor()
    private var offline = false
    private var task: Task<Void, Never>?
    private var requested = false

    func watch(_ reconnect: @escaping @MainActor @Sendable () async -> Void) {
        monitor.pathUpdateHandler = { [weak self] path in
            let online = path.status == .satisfied
            Task { @MainActor in
                guard let self else { return }
                let recovered = self.offline && online
                self.offline = !online
                if recovered { await reconnect() }
            }
        }
        monitor.start(queue: DispatchQueue(label: "beep.connectivity"))
    }

    func cancel() {
        task?.cancel()
        task = nil
    }

    func run(force: Bool, refresh: @escaping @MainActor () async -> Void) async {
        if let task {
            if force { requested = true }
            await task.value
            return
        }
        let current = Task {
            repeat {
                requested = false
                await refresh()
            } while !Task.isCancelled && requested
            if !Task.isCancelled { task = nil }
        }
        task = current
        await current.value
    }
}
