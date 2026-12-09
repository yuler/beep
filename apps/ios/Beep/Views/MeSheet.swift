import SwiftUI

/// Account, delivery health, this device, test notification, log out.
struct MeSheet: View {
    @EnvironmentObject private var session: AppSession
    @Environment(\.dismiss) private var dismiss
    @State private var confirmLogout = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    profile.padding(.bottom, 4)
                    health
                    CardGroup {
                        GroupRow(title: L("This device")) {
                            Text(session.channel?.name ?? UIDevice.current.name)
                        }
                        Button {
                            Task { await session.sendTest() }
                        } label: {
                            GroupRow(title: L("Send test notification")) {
                                if session.isSendingTest {
                                    ProgressView().controlSize(.small)
                                } else {
                                    Image(systemName: "chevron.right")
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(session.isSendingTest)
                    }
                    CardGroup {
                        Button {
                            confirmLogout = true
                        } label: {
                            GroupRow(title: L("Log out"), titleColor: BeepTheme.danger) { EmptyView() }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 8)
            }
            .navigationTitle(L("Me"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
            .refreshable { await session.refreshAll() }
            .alert(L("Log out?"), isPresented: $confirmLogout) {
                Button(L("Cancel"), role: .cancel) {}
                Button(L("Log out"), role: .destructive) {
                    Task {
                        await session.logOut()
                        dismiss()
                    }
                }
            } message: {
                Text(L("This iPhone will stop receiving notifications and be removed from your channels."))
            }
        }
        .task { await session.refreshNotificationStatus() }
    }

    private var profile: some View {
        HStack(spacing: 12) {
            AvatarView(initial: initial, size: 46)
            VStack(alignment: .leading, spacing: 2) {
                Text(session.channel?.email ?? "—")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(BeepTheme.ink)
                if let slug = session.channel?.accountSlug {
                    Text(L("Workspace %@", slug))
                        .font(.system(size: 12))
                        .foregroundStyle(BeepTheme.graySubtle)
                }
            }
        }
    }

    private var initial: String {
        let source = session.channel?.email ?? session.channel?.accountSlug ?? "B"
        return source.first.map { String($0).uppercased() } ?? "B"
    }

    private var health: some View {
        let issues = session.healthIssues
        let headerColor = issues.isEmpty ? BeepTheme.success : BeepTheme.warning
        return VStack(spacing: 0) {
            HStack(spacing: 8) {
                StatusDot(color: headerColor)
                Text(issues.isEmpty
                     ? L("Delivery is healthy")
                     : L("%d need attention; you may miss notifications", issues.count))
                    .font(.system(size: 13, weight: .medium))
                Spacer()
            }
            .foregroundStyle(headerColor)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(headerColor.opacity(0.12))

            ForEach(session.healthChecks) { check in
                Rectangle().fill(BeepTheme.line).frame(height: 1)
                HStack(spacing: 8) {
                    StatusDot(color: check.level.color)
                    Text(check.title).font(.system(size: 13)).foregroundStyle(BeepTheme.ink)
                    Text(check.detail)
                        .font(.system(size: 12))
                        .foregroundStyle(BeepTheme.graySubtle)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    if let fix = check.fix {
                        Button(fix.label) { Task { await session.perform(fix) } }
                            .font(.system(size: 12))
                            .underline()
                            .foregroundStyle(BeepTheme.ink)
                            .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
        }
        .background(BeepTheme.ground)
        .clipShape(RoundedRectangle(cornerRadius: BeepTheme.containerRadius))
        .overlay(RoundedRectangle(cornerRadius: BeepTheme.containerRadius).stroke(BeepTheme.line))
    }
}

private extension HealthFix {
    var label: String {
        switch self {
        case .openSettings, .requestPermission: return L("Turn on")
        case .registerAgain, .reload: return L("Retry")
        }
    }
}
