import SwiftUI
import UserNotifications

@main
struct BeepApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var session = AppSession.shared
    @StateObject private var appearance = AppearanceManager.shared
    @StateObject private var language = LanguageManager.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(session)
                .environmentObject(appearance)
                .environmentObject(language)
                .preferredColorScheme(appearance.colorScheme)
                .environment(\.locale, language.locale)
                .tint(BeepTheme.ink)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let hex = deviceToken.map { String(format: "%02x", $0) }.joined()
        Task { await AppSession.shared.handleAPNsToken(hex) }
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        AppSession.shared.lastPushError = error.localizedDescription
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        Task { @MainActor in await AppSession.shared.handleForegroundPush() }
        return [.banner, .list, .sound]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        let deliveryID = NotificationPayloadMapper.deliveryID(from: userInfo)
        let url = NotificationPayloadMapper.openURL(from: userInfo, apiBase: AppConfig.apiBaseURL)
        await MainActor.run {
            AppSession.shared.handleNotificationOpen(deliveryID: deliveryID, url: url)
        }
    }
}
