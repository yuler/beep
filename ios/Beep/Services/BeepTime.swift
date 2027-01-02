import Foundation

enum BeepTime {
    /// Row timestamps: "Just now", "18:17", "Yesterday", "Mon", "12/1".
    static func short(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        let locale = AppLanguage.current.locale
        if now.timeIntervalSince(date) < 60 { return L("Just now") }
        if calendar.isDate(date, inSameDayAs: now) {
            return date.formatted(.dateTime.hour().minute().locale(locale))
        }
        if calendar.isDateInYesterday(date) { return L("Yesterday") }
        if let days = calendar.dateComponents([.day], from: date, to: now).day, days < 7 {
            return date.formatted(.dateTime.weekday(.abbreviated).locale(locale))
        }
        return date.formatted(.dateTime.month(.defaultDigits).day().locale(locale))
    }

    /// Detail sheet timestamp, e.g. "Dec 9, 18:21".
    static func full(_ date: Date) -> String {
        date.formatted(.dateTime.month().day().hour().minute().locale(AppLanguage.current.locale))
    }
}
