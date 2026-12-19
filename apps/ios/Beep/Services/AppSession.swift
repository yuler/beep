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
    @Published private(set) var serverReachable = true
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
            serverReachable = true
        } catch {
            guard isCurrentSession(channelToken) else { return }
            if !handleUnauthorized(error) { serverReachable = false }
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
            serverReachable = true
            inboxLoadState = .loaded
            updateLocal { $0.prune(keeping: Set(merged.map(\.id))) }
        } catch {
            guard isCurrentSession(channelToken) else { return }
            if !handleUnauthorized(error) {
                serverReachable = false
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
            showToast(L("Test notification sent"))
            await refreshInbox()
        } catch {
            if !handleUnauthorized(error) { errorMessage = error.localizedDescription }
        }
    }

    /// Log out: unregister the channel on the server, then forget it locally.
    func logOut() async {
        if let channelToken {
            isBusy = true
            try? await api.disconnect(channelToken: channelToken)
            isBusy = false
        }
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
        serverReachable = true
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
            let delay = max(interval, 5)
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(delay))
                guard let self, !Task.isCancelled, self.pairing != nil else { return }
                await self.pollOnce(deviceCode: deviceCode)
            }
        }
    }

    private func pollOnce(deviceCode: String) async {
        guard pairing?.deviceCode == deviceCode else { return }
        if let expires = pairingExpiresAt, Date() >= expires {
            cancelPairing()
            errorMessage = L("The code expired. Please try again.")
            return
        }
        do {
            let response = try await api.pollToken(deviceCode: deviceCode)
            guard pairing?.deviceCode == deviceCode else { return }
            if let err = response.error {
                if err == "authorization_pending" || err == "slow_down" { return }
                cancelPairing()
                errorMessage = response.errorDescription ?? err
                return
            }
            if let token = response.accessToken {
                cancelPairing()
                store.saveToken(token)
                let state = LocalInboxState(pairedAt: Date())
                LocalInboxStore.save(state)
                local = state
                inboxLoadState = .loading
                channelToken = token
                await bootstrap()
            }
        } catch {
            // Network hiccup: keep polling until the code expires.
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
                systemVersion: UIDevice.current.systemVersion,
                channelName: UIDevice.current.name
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
    func handleNotificationOpen(deliveryID: String?, fallbackItem: DeliveryItem? = nil) {
        guard let targetID = deliveryID ?? fallbackItem?.id else { return }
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

    // MARK: - Delivery health

    var healthChecks: [HealthCheck] {
        [notificationCheck, apnsCheck, channelCheck, timeSensitiveCheck]
    }

    var healthIssues: [HealthCheck] { healthChecks.filter { $0.level == .warn || $0.level == .bad } }

    private var notificationCheck: HealthCheck {
        let title = L("Notification permission")
        switch notificationStatus {
        case .authorized, .provisional, .ephemeral:
            return HealthCheck(id: "notifications", title: title, level: .ok, detail: L("Allowed"), problem: "", fix: nil)
        case .denied:
            return HealthCheck(id: "notifications", title: title, level: .bad, detail: L("Off"),
                               problem: L("Notifications are off; you may miss beeps"), fix: .openSettings)
        default:
            return HealthCheck(id: "notifications", title: title, level: .warn, detail: L("Not asked yet"),
                               problem: L("Notifications are not enabled yet"), fix: .requestPermission)
        }
    }

    private var apnsCheck: HealthCheck {
        let title = L("APNs token")
        if channel == nil || channel?.deviceTokenRegistered == true {
            let env = channel?.apnsEnvironment.map { " · \($0)" } ?? ""
            return HealthCheck(id: "apns", title: title, level: .ok, detail: L("Registered") + env, problem: "", fix: nil)
        }
        let canRetry = notificationStatus == .authorized || notificationStatus == .provisional
        return HealthCheck(id: "apns", title: title, level: .bad, detail: lastPushError ?? L("Not registered"),
                           problem: L("This iPhone has no push token yet"), fix: canRetry ? .registerAgain : nil)
    }

    private var channelCheck: HealthCheck {
        let title = L("Channel")
        if !serverReachable {
            return HealthCheck(id: "channel", title: title, level: .warn, detail: L("Can't reach server"),
                               problem: L("Can't reach the Beep server"), fix: .reload)
        }
        guard let channel else {
            return HealthCheck(id: "channel", title: title, level: .ok, detail: "…", problem: "", fix: nil)
        }
        if channel.isActive {
            let seen = channel.lastSeenDate.map { BeepTime.short($0) } ?? L("Never")
            return HealthCheck(id: "channel", title: title, level: .ok, detail: L("Online · %@", seen), problem: "", fix: nil)
        }
        return HealthCheck(id: "channel", title: title, level: .bad, detail: channel.status,
                           problem: L("This channel is not active"), fix: .reload)
    }

    private var timeSensitiveCheck: HealthCheck {
        let title = L("Time Sensitive")
        switch timeSensitiveSetting {
        case .enabled:
            return HealthCheck(id: "timeSensitive", title: title, level: .ok, detail: L("On"), problem: "", fix: nil)
        case .disabled:
            return HealthCheck(id: "timeSensitive", title: title, level: .warn, detail: L("Off"),
                               problem: L("Time Sensitive notifications are off"), fix: .openSettings)
        default:
            return HealthCheck(id: "timeSensitive", title: title, level: .neutral, detail: L("Not supported"), problem: "", fix: nil)
        }
    }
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
