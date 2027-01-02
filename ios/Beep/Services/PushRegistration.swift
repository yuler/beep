import UIKit
import UserNotifications

extension AppSession {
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
            _ = try await api.registerDeviceToken(
                channelToken: channelToken,
                deviceToken: hex,
                environment: environment,
                appVersion: appVersion,
                systemVersion: UIDevice.current.systemVersion
            )
            guard isCurrentSession(channelToken) else { return }
            lastPushError = nil
            await refreshMe()
        } catch {
            guard isCurrentSession(channelToken) else { return }
            if !handleUnauthorized(error) { lastPushError = error.localizedDescription }
        }
    }

}
