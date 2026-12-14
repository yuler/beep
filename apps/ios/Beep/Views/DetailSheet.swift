import SwiftUI

struct DetailSheet: View {
    @EnvironmentObject private var session: AppSession
    @Environment(\.dismiss) private var dismiss
    let deliveryID: String

    private var entry: InboxEntry? { session.entries.first { $0.id == deliveryID } }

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
        .onAppear { session.markRead([deliveryID]) }
    }

    private func content(_ entry: InboxEntry) -> some View {
        let groupName = session.group(id: entry.groupID)?.name ?? entry.displayTitle
        let link = entry.item.openURL(apiBase: AppConfig.apiBaseURL)

        return VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Button {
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

                    Text(entry.displayTitle)
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(BeepTheme.ink)
                        .padding(.top, 10)

                    HStack(spacing: 6) {
                        if let date = entry.item.createdDate { Text(BeepTime.full(date)) }
                        if entry.item.isFailed {
                            Text("·")
                            Text(L("Delivery failed")).foregroundStyle(BeepTheme.danger)
                        }
                    }
                    .font(.system(size: 12))
                    .foregroundStyle(BeepTheme.graySubtle)
                    .padding(.top, 4)

                    if let body = entry.displayBody {
                        Text(body)
                            .font(.system(size: 15))
                            .lineSpacing(4)
                            .foregroundStyle(BeepTheme.ink)
                            .textSelection(.enabled)
                            .padding(.top, 14)
                    }

                    if let link {
                        HStack(spacing: 12) {
                            Text(L("Link"))
                                .foregroundStyle(BeepTheme.gray)
                            Spacer(minLength: 8)
                            Text(link.absoluteString)
                                .font(.system(size: 13, design: .monospaced))
                                .foregroundStyle(BeepTheme.ink)
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .textSelection(.enabled)
                        }
                        .font(.system(size: 13))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(BeepTheme.sheetCard, in: RoundedRectangle(cornerRadius: BeepTheme.noticeRadius))
                        .padding(.top, 16)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 24)
            }

            VStack(spacing: 10) {
                if let link {
                    Button {
                        UIApplication.shared.open(link)
                    } label: {
                        Text(L("Open %@", link.host() ?? L("link")))
                    }
                    .buttonStyle(CapsuleButtonStyle())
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
