import SwiftUI

/// Account, 4-item delivery health, device actions, Settings push entry, and log out.
struct MeSheet: View {
    @EnvironmentObject private var session: AppSession
    @Environment(\.dismiss) private var dismiss
    @State private var confirmLogout = false
    @State private var disconnectFailed = false

    private func disconnect() {
        Task {
            if await session.disconnect() { dismiss() }
            else { disconnectFailed = true }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    profileCard
                    healthCard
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
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(BeepTheme.graySubtle)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(session.isSendingTest)

                        NavigationLink {
                            SettingsContent()
                        } label: {
                            GroupRow(title: L("Settings"), icon: "gearshape") {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(BeepTheme.graySubtle)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    CardGroup {
                        Button {
                            confirmLogout = true
                        } label: {
                            GroupRow(title: L("Unpair"), titleColor: BeepTheme.danger) { EmptyView() }
                        }
                        .buttonStyle(.plain)
                        .disabled(session.isBusy)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .background(BeepTheme.sheetBackground)
            .navigationTitle(L("Me"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
            .refreshable { await session.refreshAll() }
            .alert(L("Could not unpair"), isPresented: $disconnectFailed) {
                Button(L("Retry")) { disconnect() }
                Button(L("Clear this device only"), role: .destructive) {
                    session.forgetDevice()
                    dismiss()
                }
                Button(L("Cancel"), role: .cancel) {}
            } message: {
                Text(L("If you clear only this device, the server may continue sending notifications."))
            }
            .alert(L("Unpair?"), isPresented: $confirmLogout) {
                Button(L("Cancel"), role: .cancel) {}
                Button(L("Unpair"), role: .destructive) {
                    disconnect()
                }
            } message: {
                Text(L("This removes the channel and its history from this device and server. Update reminders targeting its ID after pairing again."))
            }
        }
        .presentationDragIndicator(.visible)
        .presentationBackground(BeepTheme.sheetBackground)
        .presentationCornerRadius(32)
        .task { await session.refreshNotificationStatus() }
    }

    private var profileCard: some View {
        HStack(spacing: 14) {
            AvatarView(initial: initial, size: 52)
            VStack(alignment: .leading, spacing: 3) {
                Text(session.channel?.email ?? "—")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(BeepTheme.ink)
                    .lineLimit(1)
                if let slug = session.channel?.accountSlug {
                    Text(L("Workspace %@", slug))
                        .font(.system(size: 13))
                        .foregroundStyle(BeepTheme.gray)
                }
                Text(L("One device binds one workspace. Unpair to switch."))
                    .font(.system(size: 12))
                    .foregroundStyle(BeepTheme.graySubtle)
                    .padding(.top, 1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(BeepTheme.sheetCard, in: RoundedRectangle(cornerRadius: BeepTheme.cardRadius))
    }

    private var initial: String {
        let source = session.channel?.email ?? session.channel?.accountSlug ?? "B"
        return source.first.map { String($0).uppercased() } ?? "B"
    }

    private var healthCard: some View {
        let issues = session.healthIssues
        let headerColor = issues.isEmpty ? BeepTheme.success : BeepTheme.warning
        return VStack(spacing: 0) {
            HStack(spacing: 8) {
                StatusDot(color: headerColor, size: 7)
                Text(issues.isEmpty
                     ? L("Delivery is healthy")
                     : L("%d need attention; you may miss notifications", issues.count))
                    .font(.system(size: 14, weight: .medium))
                Spacer()
            }
            .foregroundStyle(headerColor)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(headerColor.opacity(0.14))

            ForEach(Array(session.healthChecks.enumerated()), id: \.element.id) { index, check in
                if index > 0 {
                    Rectangle()
                        .fill(BeepTheme.line)
                        .frame(height: 1)
                        .padding(.leading, 32)
                }
                HStack(spacing: 8) {
                    StatusDot(color: check.level.color, size: 7)
                    Text(check.title)
                        .font(.system(size: 15))
                        .foregroundStyle(BeepTheme.ink)
                    Text(check.detail)
                        .font(.system(size: 13))
                        .foregroundStyle(BeepTheme.graySubtle)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    if let fix = check.fix {
                        Button(fix.label) { Task { await session.perform(fix) } }
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(BeepTheme.ink)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(BeepTheme.ink.opacity(0.08), in: Capsule())
                            .buttonStyle(.plain)
                        .disabled(session.isBusy)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
        .background(BeepTheme.sheetCard)
        .clipShape(RoundedRectangle(cornerRadius: BeepTheme.cardRadius))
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
