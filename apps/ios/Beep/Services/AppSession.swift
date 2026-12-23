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
    @Published private(set) var notificationStatus: UNAuthorizationStatus = .notDetermined
    @Published private(set) var timeSensitiveSetting: UNNotificationSetting = .notSupported
    @Published private(set) var profileReachable = true
    @Published private(set) var inboxReachable = true
    @Published private(set) var pairing: DeviceAuthorizationResponse?
    @Published private(set) var pairingExpiresAt: Date?
    @Published private(set) var isBusy = false
    @Published private(set) var isSendingTest = false
    @Published var filter: InboxFilter = .all
    @Published var activeDetail: DetailTarget?
    @Published var toast: Toast?
    @Published var errorMessage: String?
    @Published var lastPushError: String?
    @Published var signOutReason: SignOutReason?

    private let store: TokenStore
    private let dataStore: LocalDataStore
    private var api: BeepAPIClient
    private var polling = PairingService()
    private var pollingCode: String?
    private var pollTask: Task<Void, Never>?
    private var inboxRefreshTask: Task<Void, Never>?
    /// Bumped whenever a new inbox refresh starts or the session is cleared, so a
    /// refresh that finishes late cannot clear a newer task's reference.
    private var inboxRefreshID = 0
    private var webAuthSession: ASWebAuthenticationSession?
    private let webAuthContextProvider = WebAuthPresentationContextProvider()

    var isPaired: Bool { channelToken != nil }

    init(store: TokenStore = KeychainStore(), dataStore: LocalDataStore = LocalDataStore()) {
        self.store = store
        self.dataStore = dataStore
        self.api = BeepAPIClient(baseURL: AppConfig.apiRoot)
        self.channelToken = store.loadToken()
        if channelToken != nil {
            // Installs paired before local state existed start with everything read.
            let state = LocalInboxStore.load() ?? LocalInboxState(pairedAt: Date())
            LocalInboxStore.save(state)
            local = state
            channel = dataStore.loadChannel()
            deliveries = dataStore.loadDeliveries()
            inboxLoadState = deliveries.isEmpty ? .loading : .loaded
        }
    }

    // MARK: - Inbox

    var entries: [InboxEntry] { Inbox.entries(deliveries, state: local) }

    var unreadCount: Int { entries.filter(\.isUnread).count }

    var groups: [BeepGroup] { Inbox.groups(entries, testGroupName: L("Test notifications")) }

    func group(id: String) -> BeepGroup? { groups.first { $0.id == id } }

    func markRead(_ ids: Set<String>) {
        guard !ids.isEmpty else { return }
        updateLocal { $0.markRead(ids) }
    }

    func markUnread(_ ids: Set<String>) {
        guard !ids.isEmpty else { return }
        updateLocal { $0.markUnread(ids) }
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
        updateLocal { $0.deletedIDs.formUnion(ids) }
        toast = Toast(message: L("Deleted %d", ids.count), undoIDs: ids)
    }

    func undoDelete(_ ids: Set<String>) {
        updateLocal { $0.deletedIDs.subtract(ids) }
        toast = nil
    }

    func showToast(_ message: String) {
        toast = Toast(message: message)
    }

    private func updateLocal(_ change: (inout LocalInboxState) -> Void) {
        guard var state = local else { return }
        change(&state)
        local = state
        LocalInboxStore.save(state)
        syncBadge()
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
        async let me: Void = refreshMe()
        async let inbox: Void = refreshInbox()
        _ = await (me, inbox)
    }

    func refreshMe() async {
        guard let channelToken else { return }
        do {
            let info = try await api.fetchMe(channelToken: channelToken)
            guard isCurrentSession(channelToken) else { return }
            channel = info
            dataStore.saveChannel(info)
            profileReachable = true
        } catch {
            guard isCurrentSession(channelToken) else { return }
            if !handleUnauthorized(error) { profileReachable = false }
        }
    }

    /// False when the session was cleared or replaced while a request was in flight,
    /// so a response started for a previous account must be discarded.
    private func isCurrentSession(_ token: String) -> Bool {
        !Task.isCancelled && channelToken == token
    }

    func refreshInbox() async {
        if let existing = inboxRefreshTask {
            await existing.value
            return
        }
        let task = Task<Void, Never> { [weak self] in
            await self?.performRefreshInbox()
        }
        inboxRefreshTask = task
        inboxRefreshID += 1
        let refreshID = inboxRefreshID
        await task.value
        if inboxRefreshID == refreshID {
            inboxRefreshTask = nil
        }
    }

    private func performRefreshInbox() async {
        guard let channelToken else { return }
        if deliveries.isEmpty && inboxLoadState == .failed {
            inboxLoadState = .loading
        }
        do {
            let items = try await api.fetchInbox(channelToken: channelToken)
            guard isCurrentSession(channelToken) else { return }
            let merged = dataStore.upsertDeliveries(items)
            deliveries = merged
            inboxReachable = true
            inboxLoadState = .loaded
            updateLocal { $0.prune(keeping: Set(merged.map(\.id))) }
        } catch {
            guard isCurrentSession(channelToken) else { return }
            if !handleUnauthorized(error) {
                inboxReachable = false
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
            await refreshInbox()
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
    private func handleUnauthorized(_ error: Error) -> Bool {
        guard let apiError = error as? BeepAPIError, apiError.isUnauthorized else { return false }
        clearSession(reason: .removed)
        return true
    }

    private func clearSession(reason: SignOutReason?) {
        inboxRefreshTask?.cancel()
        inboxRefreshTask = nil
        inboxRefreshID += 1
        let center = UNUserNotificationCenter.current()
        center.removeAllDeliveredNotifications()
        center.removeAllPendingNotificationRequests()
        errorMessage = nil
        store.deleteToken()
        LocalInboxStore.clear()
        dataStore.clear()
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
                let state = LocalInboxState(pairedAt: Date())
                LocalInboxStore.save(state)
                local = state
                inboxLoadState = .loading
                channelToken = token
                Task { await bootstrap() }
            }
        } catch {
            if pairing?.deviceCode == deviceCode { polling.slowDown() }
        }
    }

    // MARK: - Notifications

    func refreshNotificationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationStatus = settings.authorizationStatus
        timeSensitiveSetting = settings.timeSensitiveSetting
    }

    func requestNotificationPermissionAndRegister() async {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
            if granted {
                UIApplication.shared.registerForRemoteNotifications()
            }
        } catch {
            lastPushError = error.localizedDescription
        }
        await refreshNotificationStatus()
    }

    func handleAPNsToken(_ hex: String) async {
        guard let channelToken else { return }
        #if DEBUG
        let environment = "sandbox"
        #else
        let environment = "production"
        #endif
        let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
        do {
            let info = try await api.registerDeviceToken(
                channelToken: channelToken,
                deviceToken: hex,
                environment: environment,
                appVersion: appVersion,
                systemVersion: UIDevice.current.systemVersion
            )
            guard isCurrentSession(channelToken) else { return }
            channel = info
            dataStore.saveChannel(info)
            lastPushError = nil
            await refreshMe()
        } catch {
            guard isCurrentSession(channelToken) else { return }
            if !handleUnauthorized(error) { lastPushError = error.localizedDescription }
        }
    }

    /// Notification tap: mark read, open DetailSheet in-app (using APNs payload as immediate
    /// fallback if not yet cached), and refresh inbox in the background to hydrate full details.
    func handleNotificationOpen(deliveryID: String?, channelID: String?, fallbackItem: DeliveryItem? = nil) {
        guard let token = channelToken, let targetID = deliveryID else { return }
        guard let channelID, let channel else {
            // Resolve unidentified notifications against the authenticated inbox only.
            Task {
                await refreshInbox()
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
            Task { await refreshInbox() }
        }
    }

    func handleForegroundPush() async {
        await refreshInbox()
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
