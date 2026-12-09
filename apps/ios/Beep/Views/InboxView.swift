import SwiftUI

struct InboxView: View {
    @EnvironmentObject private var session: AppSession

    var body: some View {
        NavigationStack {
            Group {
                if session.deliveries.isEmpty {
                    ContentUnavailableView(
                        String(localized: "No notifications yet"),
                        systemImage: "bell.slash",
                        description: Text(String(localized: "When a Beep fires to this iPhone, it will show up here."))
                    )
                } else {
                    List(session.deliveries) { item in
                        NavigationLink {
                            DeliveryDetailView(item: item)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.title ?? String(localized: "Beep"))
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(BeepTheme.ink)
                                if let body = item.body, !body.isEmpty {
                                    Text(body)
                                        .font(.system(size: 14))
                                        .foregroundStyle(BeepTheme.gray)
                                        .lineLimit(2)
                                }
                                HStack {
                                    Text(item.status)
                                        .font(.system(size: 12))
                                        .foregroundStyle(statusColor(item.status))
                                    if let created = item.createdAt {
                                        Text(created)
                                            .font(.system(size: 12))
                                            .foregroundStyle(BeepTheme.gray)
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle(String(localized: "Inbox"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await session.refreshInbox() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .refreshable {
                await session.refreshInbox()
            }
        }
    }

    private func statusColor(_ status: String) -> Color {
        switch status {
        case "succeeded": return BeepTheme.success
        case "failed", "expired": return BeepTheme.danger
        default: return BeepTheme.gray
        }
    }
}

struct DeliveryDetailView: View {
    let item: DeliveryItem

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(item.title ?? "Beep")
                    .font(.system(size: 22, weight: .medium))
                if let body = item.body {
                    Text(body).font(.system(size: 15)).foregroundStyle(BeepTheme.gray)
                }
                labeled("Status", item.status)
                if let event = item.event { labeled("Event", event) }
                if let beepId = item.beepId { labeled("Beep", beepId) }
                if let url = item.url, let link = URL(string: url) ?? URL(string: url, relativeTo: AppConfig.apiBaseURL)?.absoluteURL {
                    Link(String(localized: "Open"), destination: link)
                        .buttonStyle(.bordered)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
        .navigationTitle(String(localized: "Detail"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func labeled(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.system(size: 12)).foregroundStyle(BeepTheme.gray)
            Text(value).font(.system(size: 14)).textSelection(.enabled)
        }
    }
}
