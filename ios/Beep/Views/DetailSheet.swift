import SwiftUI

struct DetailSheet: View {
    @EnvironmentObject private var session: AppSession
    @Environment(\.dismiss) private var dismiss
    let target: DetailTarget

    @State private var safariURL: IdentifiableURL?

    private var entry: InboxEntry? {
        session.inbox.entriesByID[target.id] ?? target.fallbackEntry
    }

    var body: some View {
        Group {
            if let entry {
                content(entry)
            } else {
                Color.clear.onAppear { dismiss() }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(BeepTheme.sheetBackground)
        .presentationCornerRadius(32)
        .onAppear { session.markRead([target.id]) }
        .sheet(item: $safariURL) { item in
            SafariView(url: item.url)
                .ignoresSafeArea()
        }
    }

    private func open(_ url: URL) {
        if url.isWebURL {
            safariURL = IdentifiableURL(url: url)
        } else {
            UIApplication.shared.open(url)
        }
    }

    private func content(_ entry: InboxEntry) -> some View {
        let groupName = session.group(id: entry.groupID)?.name ?? entry.displayTitle
        let link = entry.item.openURL(apiBase: AppConfig.apiBaseURL)

        return VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Button {
                        session.inbox.query = ""
                        session.filter = .beep(entry.groupID)
                        dismiss()
                    } label: {
                        Text(groupName + " ›")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(BeepTheme.gray)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(BeepTheme.ink.opacity(0.07), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(session.group(id: entry.groupID) == nil)

                    Text(entry.displayTitle)
                        .font(.title2.weight(.medium))
                        .foregroundStyle(BeepTheme.ink)
                        .padding(.top, 10)

                    HStack(spacing: 6) {
                        if let date = entry.item.createdDate { Text(BeepTime.full(date)) }
                        if entry.item.status == "unknown" {
                            Text(L("Delivery unknown"))
                        }
                        if entry.item.isFailed {
                            Text("·")
                            Text(L("Delivery failed")).foregroundStyle(BeepTheme.danger)
                        }
                    }
                    .font(.system(size: 12))
                    .foregroundStyle(BeepTheme.graySubtle)
                    .padding(.top, 4)

                    if let body = entry.detailBody {
                        MarkdownBodyView(source: body, onOpenURL: open)
                            .padding(.top, 14)
                    }

                    if let link {
                        Button {
                            open(link)
                        } label: {
                            HStack(spacing: 12) {
                                Text(L("Link"))
                                    .foregroundStyle(BeepTheme.gray)
                                Spacer(minLength: 8)
                                Text(link.absoluteString)
                                    .font(.system(size: 13, design: .monospaced))
                                    .foregroundStyle(BeepTheme.ink)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }
                            .font(.system(size: 13))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(BeepTheme.sheetCard, in: RoundedRectangle(cornerRadius: BeepTheme.noticeRadius))
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 16)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 24)
            }

            VStack(spacing: 10) {
                if let link {
                    Button {
                        open(link)
                    } label: {
                        Text(L("Open %@", link.host() ?? L("link")))
                    }
                    .buttonStyle(CapsuleButtonStyle())
                }
                Menu {
                    ReminderOptions(item: entry.item)
                } label: {
                    Label(L("Remind me later"), systemImage: "clock")
                        .frame(minHeight: 44)
                }
                HStack(spacing: 8) {
                    Button {
                        UIPasteboard.general.string = entry.displayBody ?? entry.displayTitle
                        session.showToast(L("Copied"))
                    } label: {
                        Label(L("Copy body"), systemImage: "doc.on.doc")
                    }
                    .buttonStyle(CapsuleButtonStyle(kind: .ghost, small: true))

                    Button {
                        session.delete([entry.id])
                        dismiss()
                    } label: {
                        Label(L("Delete"), systemImage: "trash")
                    }
                    .buttonStyle(CapsuleButtonStyle(kind: .ghost, small: true, tint: BeepTheme.danger))
                }
            }
            .padding(.vertical, 16)
        }
        .padding(.horizontal, 18)
    }
}
