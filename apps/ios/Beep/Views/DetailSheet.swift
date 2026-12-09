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
        .onAppear { session.markRead([deliveryID]) }
    }

    private func content(_ entry: InboxEntry) -> some View {
        let groupName = session.group(id: entry.groupID)?.name ?? entry.item.title ?? "Beep"
        let link = entry.item.openURL(apiBase: AppConfig.apiBaseURL)

        return VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Button {
                        session.filter = .beep(entry.groupID)
                        dismiss()
                    } label: {
                        Text(groupName + " ›")
                            .font(.system(size: 12))
                            .foregroundStyle(BeepTheme.gray)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .overlay(RoundedRectangle(cornerRadius: BeepTheme.controlRadius).stroke(BeepTheme.line))
                    }
                    .buttonStyle(.plain)

                    Text(entry.item.title ?? "Beep")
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

                    if let body = entry.item.body, !body.isEmpty {
                        Text(body)
                            .font(.system(size: 15))
                            .lineSpacing(4)
                            .foregroundStyle(BeepTheme.ink)
                            .textSelection(.enabled)
                            .padding(.top, 14)
                    }

                    if let link {
                        HStack {
                            Text(L("Link")).foregroundStyle(BeepTheme.gray)
                            Spacer(minLength: 12)
                            Text(link.absoluteString)
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .textSelection(.enabled)
                        }
                        .font(.system(size: 13))
                        .padding(.vertical, 9)
                        .overlay(alignment: .top) { Rectangle().fill(BeepTheme.line).frame(height: 1) }
                        .overlay(alignment: .bottom) { Rectangle().fill(BeepTheme.line).frame(height: 1) }
                        .padding(.top, 14)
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
                        UIPasteboard.general.string = entry.item.body ?? entry.item.title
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
        .padding(.horizontal, 20)
    }
}
