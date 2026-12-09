import SwiftUI

/// One delivery inside a card: unread dot, body, time, and optionally the beep name.
struct EntryRow: View {
    let entry: InboxEntry
    /// Shown under the text in search results.
    var groupName: String? = nil
    var highlight: String = ""
    var selecting = false

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if !selecting {
                Group {
                    if entry.isUnread { StatusDot(color: BeepTheme.ink) }
                }
                .frame(width: 8, alignment: .leading)
                .padding(.top, 6)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(highlighted(entry.text, query: highlight))
                        .font(.system(size: 14, weight: entry.isUnread ? .medium : .regular))
                        .foregroundStyle(entry.isUnread ? BeepTheme.ink : BeepTheme.gray)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let date = entry.item.createdDate {
                        Text(BeepTime.short(date))
                            .font(.system(size: 12))
                            .foregroundStyle(BeepTheme.graySubtle)
                    }
                }
                if let groupName {
                    Text(groupName)
                        .font(.system(size: 11))
                        .foregroundStyle(BeepTheme.graySubtle)
                }
                if entry.item.isFailed {
                    Text(L("Delivery failed"))
                        .font(.system(size: 11))
                        .foregroundStyle(BeepTheme.danger)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
