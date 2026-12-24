import AuthenticationServices
import Combine
import Foundation
import UIKit
import UserNotifications

enum InboxLoadState: Equatable, Sendable {
    case loading
    case loaded
    case failed
}

enum SignOutReason: Equatable {
    /// 401: the channel was deleted, disabled, or its token revoked on the web.
    case removed
}

struct DetailTarget: Identifiable, Hashable, Sendable {
    let id: String
    /// Temporary entry synthesized from APNs payload so cold-start taps show DetailSheet
    /// immediately while the inbox refresh fetches the full server delivery.
    var fallbackEntry: InboxEntry? = nil
}

struct Toast: Identifiable, Equatable {
    let id = UUID()
    let message: String
    /// Deliveries to restore when the user taps Undo.
    var undoIDs: Set<String>? = nil
}

enum HealthLevel { case ok, warn, bad, neutral }

enum HealthFix { case openSettings, requestPermission, registerAgain, reload }

struct HealthCheck: Identifiable {
    let id: String
    let title: String
    let level: HealthLevel
    let detail: String
    /// One-line description shown on the home warning bar.
    let problem: String
    let fix: HealthFix?
}

@MainActor
final class AppSession: ObservableObject {
    static let shared = AppSession()

    @Published private(set) var channelToken: String?
    @Published private(set) var channel: ChannelInfo?
    @Published private(set) var deliveries: [DeliveryItem] = []
    @Published private(set) var inboxLoadState: InboxLoadState = .loading
    @Published private(set) var local: LocalInboxState?
    @Published var notificationStatus: UNAuthorizationStatus = .notDetermined
    @Published var timeSensitiveSetting: UNNotificationSetting = .notSupported
    @Published private(set) var profileReachable = true
    @Published private(set) var inboxReachable = true
    @Published private(set) var pairing: DeviceAuthorizationResponse?
    @Published private(set) var pairingExpiresAt: Date?
    @Published private(set) var isBusy = false
    @Published private(set) var isSendingTest = false
    @Published var filter: InboxFilter = .all
    @Published var activeDetail: DetailTarget?
    @Published var toast: Toast? { didSet { if toast?.undoIDs == nil { undoItems = [] } } }
    @Published var errorMessage: String?
    @Published var lastPushError: String?
    @Published var signOutReason: SignOutReason?

    private let store: TokenStore
    private let dataStore: LocalDataStore
    var api: BeepAPIClient
    private var polling = PairingService()
    private var pollingCode: String?
    private var pollTask: Task<Void, Never>?
    private let sync = InboxSync()
    private var webAuthSession: ASWebAuthenticationSession?
    private let webAuthContextProvider = WebAuthPresentationContextProvider()

    var isPaired: Bool { channelToken != nil }

    init(store: TokenStore = KeychainStore(), dataStore: LocalDataStore = LocalDataStore()) {
        self.store = store
        self.dataStore = dataStore
        self.api = BeepAPIClient(baseURL: AppConfig.apiRoot)
        self.channelToken = store.loadToken()
        sync.watch { [weak self] in
            guard let self, isPaired, !inboxReachable || !profileReachable else { return }
            await refreshAll()
        }
        if let channelToken {
            do {
                if let state = try dataStore.openArchive(token: channelToken) {
                    local = state
                    channel = dataStore.loadChannel()
                    deliveries = try dataStore.readArchive()
                    applyRetention()
                    inboxLoadState = deliveries.isEmpty ? .loading : .loaded
                }
            } catch { inboxLoadState = .failed }
        }
    }

    private var pairedAt: Date?
    private var undoItems: [DeliveryItem] = []

    // MARK: - Inbox

    var entries: [InboxEntry] { Inbox.entries(deliveries, state: local) }

    var unreadCount: Int { entries.filter(\.isUnread).count }

    var groups: [BeepGroup] { Inbox.groups(entries, testGroupName: L("Test notifications")) }

    func group(id: String) -> BeepGroup? { groups.first { $0.id == id } }

    func markRead(_ ids: Set<String>) {
        guard !ids.isEmpty else { return }
        updateLocal(ids) { $0.markRead(ids) }
    }

    func markUnread(_ ids: Set<String>) {
        guard !ids.isEmpty else { return }
        updateLocal(ids) { $0.markUnread(ids) }
    }

    func toggleRead(_ entry: InboxEntry) {
        if entry.isUnread {
            markRead([entry.id])
        } else {
            markUnread([entry.id])
        }
    }

    func markAllRead() {
        markRead(Set(entries.map(\.id)))
    }

    /// Hides deliveries from this device's inbox; the toast offers Undo.
    func delete(_ ids: Set<String>) {
        guard !ids.isEmpty else { return }
        let removed = deliveries.filter { ids.contains($0.id) }
        guard updateLocal(ids, purge: true, { $0.deletedIDs.formUnion(ids) }) else { return }
        undoItems = removed
        toast = Toast(message: L("Deleted %d", ids.count), undoIDs: ids)
    }

    func undoDelete(_ ids: Set<String>) {
        guard toast?.undoIDs == ids else { return }
        do {
            try dataStore.merge(undoItems)
            if updateLocal(ids, { $0.deletedIDs.subtract(ids) }) {
                deliveries = try dataStore.readArchive()
                syncBadge()
                toast = nil
            }
        } catch { errorMessage = error.localizedDescription }
    }

    func applyRetention(clearAll: Bool = false) {
        let days = UserDefaults.standard.integer(forKey: "beep.retention")
        let cutoff = Date().addingTimeInterval(-Double(days) * 86400)
        var ids = Set(deliveries.filter {
            clearAll || (days > 0 && ($0.createdDate ?? .distantFuture) < cutoff)
        }.map(\.id))
        ids.formUnion(local?.deletedIDs.intersection(deliveries.map(\.id)) ?? [])
        if !ids.isEmpty { updateLocal(ids, purge: true) { $0.deletedIDs.formUnion(ids) } }
    }

    func showToast(_ message: String) {
        toast = Toast(message: message)
    }

    @discardableResult
    private func updateLocal(_ ids: Set<String>, purge: Bool = false, _ change: (inout LocalInboxState) -> Void) -> Bool {
        guard var state = local else { return false }
        change(&state)
        do {
            try dataStore.persist(state, ids: ids, purge: purge)
            if purge { deliveries.removeAll { ids.contains($0.id) } }
            local = state
            syncBadge()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func syncBadge() {
        let count = isPaired ? unreadCount : 0
        Task {
            try? await UNUserNotificationCenter.current().setBadgeCount(count)
        }
    }

    // MARK: - Lifecycle

    func refreshAPIBase() {
        api = BeepAPIClient(baseURL: AppConfig.apiRoot)
    }

    func bootstrap() async {
        refreshAPIBase()
        guard channelToken != nil else { return }
        await refreshAll()
        await requestNotificationPermissionAndRegister()
    }

    /// Scene became active: refresh state and check a pending pairing right away.
    func didBecomeActive() async {
        await refreshNotificationStatus()
        if let pairing {
            await pollOnce(deviceCode: pairing.deviceCode)
        } else if channelToken != nil {
            await refreshAll()
        }
    }

    func refreshAll() async {
        if local == nil {
            await refreshMe()
            if local != nil { await refreshInbox() }
            return
        }
        async let me: Void = refreshMe()
        async let inbox: Void = refreshInbox()
        _ = await (me, inbox)
    }

    func refreshMe() async {
        guard let channelToken else { return }
        do {
            let info = try await api.fetchMe(channelToken: channelToken)
            guard isCurrentSession(channelToken) else { return }
            if local == nil {
                local = try dataStore.verify(info, token: channelToken, pairedAt: pairedAt)
                deliveries = try dataStore.readArchive()
                applyRetention()
            }
            try dataStore.verifyOwner(info.id)
            channel = info
            dataStore.saveChannel(info)
            profileReachable = true
        } catch {
            guard isCurrentSession(channelToken) else { return }
            if !handleUnauthorized(error) {
                profileReachable = false
                if local == nil { inboxLoadState = .failed }
            }
        }
    }

    /// False when the session was cleared or replaced while a request was in flight,
    /// so a response started for a previous account must be discarded.
    func isCurrentSession(_ token: String) -> Bool {
        !Task.isCancelled && channelToken == token
    }

    func refreshInbox(force: Bool = false) async {
        await sync.run(force: force) { [weak self] in await self?.performRefreshInbox() }
    }

    private func performRefreshInbox() async {
        guard let channelToken else { return }
        if local == nil { await refreshMe() }
        guard local != nil, isCurrentSession(channelToken) else { return }
        if deliveries.isEmpty && inboxLoadState == .failed {
            inboxLoadState = .loading
        }
        do {
            var cursor = try dataStore.loadCursor()
            while isCurrentSession(channelToken) {
                let page = try await api.fetchInbox(channelToken: channelToken, cursor: cursor)
                guard isCurrentSession(channelToken) else { return }
                let more = try cursor.advance(page)
                try dataStore.commit(page.deliveries.filter { local?.deletedIDs.contains($0.id) != true }, cursor: cursor)
                if !page.deliveries.isEmpty {
                    deliveries = try dataStore.readArchive()
                    applyRetention()
                }
                inboxReachable = true
                inboxLoadState = .loaded
                syncBadge()
                if !more { break }
            }
        } catch {
            guard isCurrentSession(channelToken) else { return }
            if !handleUnauthorized(error) {
                inboxReachable = false
                if local == nil { await refreshMe() }
        guard local != nil, isCurrentSession(channelToken) else { return }
        if deliveries.isEmpty && inboxLoadState != .loaded {
                    inboxLoadState = .failed
                }
            }
        }
    }

    func sendTest() async {
        guard let channelToken, !isSendingTest else { return }
        isSendingTest = true
        defer { isSendingTest = false }
        do {
            try await api.sendTest(channelToken: channelToken)
            guard isCurrentSession(channelToken) else { return }
            showToast(L("Test accepted by APNs"))
            await refreshInbox(force: true)
        } catch {
            guard isCurrentSession(channelToken) else { return }
            if !handleUnauthorized(error) { errorMessage = error.localizedDescription }
        }
    }

    func disconnect() async -> Bool {
        guard let token = channelToken, !isBusy else { return false }
        isBusy = true
        defer { isBusy = false }
        do {
            try await api.disconnect(channelToken: token)
        } catch {
            guard isCurrentSession(token) else { return false }
            return handleUnauthorized(error)
        }
        guard isCurrentSession(token) else { return false }
        forgetDevice()
        return true
    }

    func forgetDevice() {
        clearSession(reason: nil)
    }

    /// Returns true when the error was a 401 and the session was cleared.
    func handleUnauthorized(_ error: Error) -> Bool {
        guard let apiError = error as? BeepAPIError, apiError.isUnauthorized else { return false }
        clearSession(reason: .removed)
        return true
    }

    private func clearSession(reason: SignOutReason?) {
        sync.cancel()
        let center = UNUserNotificationCenter.current()
        center.removeAllDeliveredNotifications()
        center.removeAllPendingNotificationRequests()
        errorMessage = nil
        store.deleteToken()
        pairedAt = nil
        dataStore.forgetArchive()
        channelToken = nil
        channel = nil
        deliveries = []
        inboxLoadState = .loading
        local = nil
        filter = .all
        activeDetail = nil
        toast = nil
        lastPushError = nil
        inboxReachable = true
        profileReachable = true
        signOutReason = reason
        cancelPairing()
        syncBadge()
    }

    // MARK: - Pairing

    func startPairing() async {
        errorMessage = nil
        signOutReason = nil
        isBusy = true
        defer { isBusy = false }
        refreshAPIBase()
        do {
            let auth = try await api.createAuthorization(channelName: UIDevice.current.name)
            pairing = auth
            pairingExpiresAt = Date().addingTimeInterval(TimeInterval(auth.expiresIn))
            startPolling(deviceCode: auth.deviceCode, interval: auth.interval)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Opens the verification page in an in-app Safari sheet sharing Safari cookies.
    /// Background polling auto-dismisses the sheet as soon as approval completes.
    func openVerification() {
        guard let raw = pairing?.verificationUriComplete, let url = URL(string: raw) else { return }
        webAuthSession?.cancel()
        let authSession = ASWebAuthenticationSession(
            url: url,
            callback: .customScheme("beep")
        ) { [weak self] _, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.webAuthSession = nil
                if let code = self.pairing?.deviceCode {
                    await self.pollOnce(deviceCode: code)
                }
            }
        }
        authSession.presentationContextProvider = webAuthContextProvider
        authSession.prefersEphemeralWebBrowserSession = false
        webAuthSession = authSession
        authSession.start()
    }

    /// Link for a desktop browser that is already signed in.
    func copyVerificationLink() {
        UIPasteboard.general.string = pairing?.verificationUriComplete
    }

    func cancelPairing() {
        pollTask?.cancel()
        pollTask = nil
        webAuthSession?.cancel()
        webAuthSession = nil
        pairing = nil
        pairingExpiresAt = nil
    }

    private func startPolling(deviceCode: String, interval: Int) {
        pollTask?.cancel()
        pollTask = Task { [weak self] in
            self?.polling.start(interval: interval)
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(self?.polling.delay ?? 5))
                guard let self, !Task.isCancelled, self.pairing != nil else { return }
                await self.pollOnce(deviceCode: deviceCode)
            }
        }
    }

    private func pollOnce(deviceCode: String) async {
        guard pairing?.deviceCode == deviceCode, pollingCode == nil else { return }
        pollingCode = deviceCode
        defer { pollingCode = nil }
        if let expires = pairingExpiresAt, Date() >= expires {
            cancelPairing()
            errorMessage = L("The code expired. Please try again.")
            return
        }
        do {
            let response = try await api.pollToken(deviceCode: deviceCode)
            guard pairing?.deviceCode == deviceCode else { return }
            if let err = response.error {
                if err == "authorization_pending" { return }
                if err == "slow_down" { polling.slowDown(); return }
                cancelPairing()
                errorMessage = response.errorDescription ?? err
                return
            }
            if let token = response.accessToken {
                cancelPairing()
                guard store.saveToken(token) else {
                    errorMessage = L("Could not save the pairing. Please try again.")
                    return
                }
                pairedAt = Date()
                inboxLoadState = .loading
                channelToken = token
                Task { await bootstrap() }
            }
        } catch {
            if pairing?.deviceCode == deviceCode { polling.slowDown() }
        }
    }

    // Device authorization and registration live in PushRegistration.swift.

    /// Notification tap: mark read, open DetailSheet in-app (using APNs payload as immediate
    /// fallback if not yet cached), and refresh inbox in the background to hydrate full details.
    func handleNotificationOpen(deliveryID: String?, channelID: String?, fallbackItem: DeliveryItem? = nil) {
        guard let token = channelToken, let targetID = deliveryID else { return }
        guard let channelID, let channel else {
            // Resolve unidentified notifications against the authenticated inbox only.
            Task {
                await refreshInbox(force: true)
                guard isCurrentSession(token), entries.contains(where: { $0.id == targetID }) else { return }
                activeDetail = DetailTarget(id: targetID)
            }
            return
        }
        guard channelID == channel.id, local?.deletedIDs.contains(targetID) != true else { return }
        if let deliveryID { markRead([deliveryID]) }
        let fallbackEntry = fallbackItem.map {
            InboxEntry(
                item: $0,
                groupID: $0.beepId ?? Inbox.testGroupID,
                isUnread: false
            )
        }
        activeDetail = DetailTarget(id: targetID, fallbackEntry: fallbackEntry)
        if isPaired {
            Task { await refreshInbox(force: true) }
        }
    }

    func handleForegroundPush() async {
        await refreshInbox(force: true)
    }

    func perform(_ fix: HealthFix) async {
        switch fix {
        case .openSettings:
            if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                _ = await UIApplication.shared.open(url)
            }
        case .requestPermission, .registerAgain:
            await requestNotificationPermissionAndRegister()
        case .reload:
            await refreshAll()
        }
    }

    // Health checks live in DeliveryHealth.swift.
}

@MainActor
private final class WebAuthPresentationContextProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)
            ?? UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first
                .map { ASPresentationAnchor(windowScene: $0) }
            ?? ASPresentationAnchor()
    }
}
