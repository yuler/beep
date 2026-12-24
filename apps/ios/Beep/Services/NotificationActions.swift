import SwiftUI
import UserNotifications

enum NotificationActions {
    static let category = "beep.delivery"
    static let read = "beep.read"
    static let open = "beep.open"
    static let later = "beep.later"

    static func register() {
        let actions = [
            UNNotificationAction(identifier: read, title: L("Mark as read"), options: []),
            UNNotificationAction(identifier: later, title: L("Remind me later"), options: .foreground),
            UNNotificationAction(identifier: open, title: L("Open link"), options: .foreground)
        ]
        let group = UNNotificationCategory(identifier: category, actions: actions, intentIdentifiers: [], options: [])
        UNUserNotificationCenter.current().setNotificationCategories([group])
    }
}

enum ReminderDelay: String, CaseIterable {
    case five = "In 5 minutes"
    case fifteen = "In 15 minutes"
    case hour = "In 1 hour"
    case morning = "Tomorrow at 9 AM"

    func interval(from now: Date, calendar: Calendar = .current) -> TimeInterval {
        switch self {
        case .five: return 300
        case .fifteen: return 900
        case .hour: return 3600
        case .morning:
            let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) ?? now
            let time = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: tomorrow)
            return time?.timeIntervalSince(now) ?? 86400
        }
    }

    static func identifier(_ id: String) -> String { "beep.reminder." + id }
}

extension AppSession {
    func handleAction(_ action: String, channelID: String?, deliveryID: String?, item: DeliveryItem?) {
        if action == UNNotificationDefaultActionIdentifier {
            handleNotificationOpen(deliveryID: deliveryID, channelID: channelID, fallbackItem: item)
            return
        }
        guard isPaired, let channelID, channelID == channel?.id, let id = deliveryID,
              local?.deletedIDs.contains(id) == false else { return }
        let delivery = inbox.entriesByID[id]?.item ?? item
        switch action {
        case NotificationActions.read:
            markRead([id])
        case NotificationActions.later:
            reminderTarget = delivery
        case NotificationActions.open:
            if let url = delivery?.openURL(apiBase: AppConfig.apiBaseURL), url.isWebURL, url.host != nil {
                markRead([id])
                UIApplication.shared.open(url)
            } else {
                handleNotificationOpen(deliveryID: id, channelID: channelID, fallbackItem: item)
            }
        default: break
        }
    }

    func remind(_ item: DeliveryItem, after delay: ReminderDelay) async {
        guard let channel, let token = channelToken, local?.deletedIDs.contains(item.id) == false else { return }
        let content = UNMutableNotificationContent()
        content.title = item.title ?? "Beep"
        content.body = item.body ?? ""
        content.sound = .default
        content.categoryIdentifier = NotificationActions.category
        var data = ["channel_id": channel.id, "delivery_id": item.id]
        data["url"] = item.url
        data["beep_id"] = item.beepId
        data["event"] = item.event
        content.userInfo = ["data": data]
        let request = UNNotificationRequest(identifier: ReminderDelay.identifier(item.id), content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: delay.interval(from: Date()), repeats: false))
        let center = UNUserNotificationCenter.current()
        do {
            try await center.add(request)
            guard isCurrentSession(token), local?.deletedIDs.contains(item.id) == false else {
                center.removePendingNotificationRequests(withIdentifiers: [request.identifier])
                return
            }
            showToast(L("Reminder scheduled"))
        } catch {
            if isCurrentSession(token) { errorMessage = error.localizedDescription }
        }
    }
}

struct ReminderOptions: View {
    @EnvironmentObject private var session: AppSession
    let item: DeliveryItem

    var body: some View {
        ForEach(ReminderDelay.allCases, id: \.self) { delay in
            Button(L(delay.rawValue)) {
                Task { await session.remind(item, after: delay) }
            }
        }
    }
}
