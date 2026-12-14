import SwiftUI

/// Compact notification row: unread dot, line 1 (title + optional beep pill + time),
/// and line 2 (single-line truncated body).
struct EntryRow: View {
    let entry: InboxEntry
    /// Shown as a capsule pill on line 1 when distinct from the row title.
    var groupName: String? = nil
    var highlight: String = ""
    var selecting = false

    private var beepPillName: String? {
        guard let groupName, !groupName.isEmpty, groupName != entry.displayTitle else { return nil }
        return groupName
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if !selecting {
                Group {
                    if entry.isUnread { StatusDot(color: BeepTheme.ink, size: 7) }
                }
                .frame(width: 8, alignment: .leading)
                .padding(.top, 7)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .center, spacing: 6) {
                    Text(highlighted(entry.displayTitle, query: highlight))
                        .font(.system(size: 16, weight: entry.isUnread ? .medium : .regular))
                        .foregroundStyle(entry.isUnread ? BeepTheme.ink : BeepTheme.gray)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: 6) {
                        if entry.item.isFailed {
                            Text(L("Failed"))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(BeepTheme.danger)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(BeepTheme.danger.opacity(0.14), in: Capsule())
                        }
                        if let pill = beepPillName {
                            Text(pill)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(BeepTheme.gray)
                                .lineLimit(1)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(BeepTheme.ink.opacity(0.06), in: Capsule())
                        }
                        if let date = entry.item.createdDate {
                            Text(BeepTime.short(date))
                                .font(.system(size: 12))
                                .foregroundStyle(BeepTheme.graySubtle)
                                .fixedSize()
                        }
                    }
                }

                if let body = entry.displayBody {
                    Text(highlighted(body, query: highlight))
                        .font(.system(size: 14))
                        .foregroundStyle(BeepTheme.gray)
                        .lineLimit(1)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
