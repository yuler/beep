import Foundation
import UserNotifications

extension AppSession {
    // MARK: - Delivery health

    var healthChecks: [HealthCheck] {
        [notificationCheck, apnsCheck, channelCheck, inboxCheck, timeSensitiveCheck]
    }

    private var inboxCheck: HealthCheck {
        HealthCheck(id: "sync", title: L("Inbox sync"),
                    level: inboxReachable ? .ok : .warn,
                    detail: inboxReachable ? L("Connected") : L("Refresh failed"),
                    problem: L("Refresh failed"), fix: inboxReachable ? nil : .reload)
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
        if lastPushError == nil && channel == nil {
            return HealthCheck(id: "apns", title: title, level: .neutral, detail: L("Checking…"), problem: "", fix: nil)
        }
        if lastPushError == nil && channel?.deviceTokenRegistered == true {
            let env = channel?.apnsEnvironment.map { " · \($0)" } ?? ""
            return HealthCheck(id: "apns", title: title, level: .ok, detail: L("Registered") + env, problem: "", fix: nil)
        }
        let canRetry = notificationStatus == .authorized || notificationStatus == .provisional
        return HealthCheck(id: "apns", title: title, level: .bad, detail: lastPushError ?? L("Not registered"),
                           problem: L("This iPhone has no push token yet"), fix: canRetry ? .registerAgain : nil)
    }

    private var channelCheck: HealthCheck {
        let title = L("Channel")
        if !profileReachable {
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
