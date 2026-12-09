import Combine
import Foundation
import UIKit
import UserNotifications

@MainActor
final class AppSession: ObservableObject {
    static let shared = AppSession()

    @Published private(set) var channelToken: String?
    @Published private(set) var channel: ChannelInfo?
    @Published private(set) var deliveries: [DeliveryItem] = []
    @Published var pairing: DeviceAuthorizationResponse?
    @Published var isPairing = false
    @Published var isBusy = false
    @Published var errorMessage: String?
    @Published var lastPushError: String?
    @Published var pendingOpenURL: URL?

    private let store: TokenStore
    private var api: BeepAPIClient
    private var pollTask: Task<Void, Never>?

    var isPaired: Bool { channelToken != nil }

    init(store: TokenStore = KeychainStore(), api: BeepAPIClient = BeepAPIClient()) {
        self.store = store
        self.api = api
        self.channelToken = store.loadToken()
    }

    func refreshAPIBase() {
        api = BeepAPIClient(baseURL: AppConfig.apiRoot)
    }

    func bootstrap() async {
        refreshAPIBase()
        guard let channelToken else { return }
        do {
            channel = try await api.fetchMe(channelToken: channelToken)
            await refreshInbox()
            await requestNotificationPermissionAndRegister()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func startPairing() async {
        errorMessage = nil
        isBusy = true
        defer { isBusy = false }
        refreshAPIBase()
        let name = UIDevice.current.name
        do {
            let auth = try await api.createAuthorization(channelName: name)
            pairing = auth
            isPairing = true
            startPolling(deviceCode: auth.deviceCode, interval: auth.interval)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func openVerification() {
        guard let raw = pairing?.verificationUriComplete, let url = URL(string: raw) else { return }
        UIApplication.shared.open(url)
    }

    func cancelPairing() {
        pollTask?.cancel()
        pollTask = nil
        isPairing = false
        pairing = nil
    }

    func refreshInbox() async {
        guard let channelToken else { return }
        do {
            deliveries = try await api.fetchInbox(channelToken: channelToken)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func disconnect() async {
        guard let channelToken else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            try await api.disconnect(channelToken: channelToken)
        } catch {
            // Local sign-out even if server call fails (already revoked).
            errorMessage = error.localizedDescription
        }
        store.deleteToken()
        self.channelToken = nil
        channel = nil
        deliveries = []
        cancelPairing()
    }

    func renameLocally(_ name: String) {
        // Name is set during web approval; keep local display in sync if server returns it.
        if var channel {
            // ChannelInfo is a let-struct; refresh from server instead.
            _ = name
            _ = channel
        }
    }

    func handleAPNsToken(_ hex: String) async {
        guard let channelToken else { return }
        #if DEBUG
        let environment = "sandbox"
        #else
        let environment = "production"
        #endif
        let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
        let systemVersion = UIDevice.current.systemVersion
        do {
            channel = try await api.registerDeviceToken(
                channelToken: channelToken,
                deviceToken: hex,
                environment: environment,
                appVersion: appVersion,
                systemVersion: systemVersion,
                channelName: UIDevice.current.name
            )
        } catch {
            lastPushError = error.localizedDescription
        }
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
    }

    func handleNotificationOpen(userInfo: [AnyHashable: Any]) {
        if let url = NotificationPayloadMapper.openURL(from: userInfo, apiBase: AppConfig.apiBaseURL) {
            pendingOpenURL = url
        }
    }

    private func startPolling(deviceCode: String, interval: Int) {
        pollTask?.cancel()
        pollTask = Task { [weak self] in
            let delay = max(interval, 5)
            while let self, !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(delay) * 1_000_000_000)
                if Task.isCancelled { return }
                do {
                    let response = try await self.api.pollToken(deviceCode: deviceCode)
                    if let err = response.error {
                        if err == "authorization_pending" || err == "slow_down" {
                            continue
                        }
                        await MainActor.run {
                            self.errorMessage = response.errorDescription ?? err
                            self.cancelPairing()
                        }
                        return
                    }
                    if let token = response.accessToken {
                        await MainActor.run {
                            self.store.saveToken(token)
                            self.channelToken = token
                            self.cancelPairing()
                        }
                        await self.bootstrap()
                        return
                    }
                } catch {
                    await MainActor.run {
                        self.errorMessage = error.localizedDescription
                    }
                }
            }
        }
    }
}
