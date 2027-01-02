import SwiftUI
import UIKit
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
                .environment(\.locale, language.locale)
                .tint(BeepTheme.ink)
                .background(WindowAppearanceBridge(style: appearance.userInterfaceStyle))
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
        NotificationActions.register()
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
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping @Sendable (UNNotificationPresentationOptions) -> Void
    ) {
        handleWillPresent(completionHandler: completionHandler)
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping @Sendable () -> Void
    ) {
        handleDidReceive(
            userInfo: response.notification.request.content.userInfo,
            action: response.actionIdentifier,
            completionHandler: completionHandler
        )
    }

    nonisolated func handleWillPresent(
        completionHandler: @escaping @Sendable (UNNotificationPresentationOptions) -> Void
    ) {
        Task { @MainActor in
            completionHandler([.banner, .list, .sound])
            await AppSession.shared.handleForegroundPush()
        }
    }

    nonisolated func handleDidReceive(
        userInfo: [AnyHashable: Any],
        action: String = UNNotificationDefaultActionIdentifier,
        completionHandler: @escaping @Sendable () -> Void
    ) {
        let channelID = (userInfo["data"] as? [String: Any])?["channel_id"] as? String
        let deliveryID = NotificationPayloadMapper.deliveryID(from: userInfo)
        let fallbackItem = NotificationPayloadMapper.fallbackItem(from: userInfo)
        Task { @MainActor in
            AppSession.shared.handleAction(action, channelID: channelID, deliveryID: deliveryID, item: fallbackItem)
            completionHandler()
        }
    }
}

/// Syncs `UIWindow.overrideUserInterfaceStyle` on window attach and mode changes so
/// presented sheets, alerts, menus, keyboard, and status bar stay in sync with Settings.
private struct WindowAppearanceBridge: UIViewRepresentable {
    let style: UIUserInterfaceStyle

    func makeUIView(context: Context) -> AppearanceObserverView {
        let view = AppearanceObserverView()
        view.style = style
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ uiView: AppearanceObserverView, context: Context) {
        uiView.style = style
        uiView.apply()
    }

    final class AppearanceObserverView: UIView {
        var style: UIUserInterfaceStyle = .unspecified

        override func didMoveToWindow() {
            super.didMoveToWindow()
            apply()
        }

        func apply() {
            guard let window else { return }
            let windows = window.windowScene?.windows ?? [window]
            for target in windows where target.overrideUserInterfaceStyle != style {
                target.overrideUserInterfaceStyle = style
            }
        }
    }
}
