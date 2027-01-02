import SwiftUI

/// Standalone Settings sheet opened from the Home ⋯ menu.
struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            SettingsContent()
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .close) { dismiss() }
                    }
                }
        }
        .presentationDragIndicator(.visible)
        .presentationBackground(BeepTheme.sheetBackground)
        .presentationCornerRadius(32)
    }
}

/// Shared Settings body used both when pushed from MeSheet and when presented as SettingsSheet.
struct SettingsContent: View {
    @EnvironmentObject private var session: AppSession
    @AppStorage("beep.retention") private var days = 0
    @State private var confirmClear = false
    @EnvironmentObject private var appearance: AppearanceManager
    @EnvironmentObject private var language: LanguageManager

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SectionLabel(text: L("General"))
                CardGroup {
                    GroupRow(title: L("Appearance")) {
                        IconSegmented(
                            options: [
                                (.system, "circle.lefthalf.filled", L("System")),
                                (.light, "sun.max", L("Light")),
                                (.dark, "moon", L("Dark")),
                            ],
                            selection: $appearance.mode
                        )
                    }

                    GroupRow(title: L("Language")) {
                        Menu {
                            Picker(L("Language"), selection: $language.language) {
                                Text(L("System")).tag(AppLanguage.system)
                                Text("中文").tag(AppLanguage.zhHans)
                                Text("English").tag(AppLanguage.en)
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text(languageDisplayName)
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.system(size: 12, weight: .medium))
                                    .opacity(0.7)
                            }
                            .foregroundStyle(BeepTheme.gray)
                        }
                    }
                }

                SectionLabel(text: L("Notifications"))
                CardGroup {
                    Button {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        GroupRow(title: L("System notification settings")) {
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 13, weight: .semibold))
                        }
                    }
                    .buttonStyle(.plain)
                }

                if !session.mutes.isEmpty {
                    SectionLabel(text: L("Muted sources"))
                    CardGroup {
                        ForEach(session.mutes.keys.sorted(), id: \.self) { id in
                            GroupRow(title: session.group(id: id)?.name ?? id) {
                                MuteMenu(source: id)
                            }
                        }
                    }
                }

                SectionLabel(text: L("Local history"))
                CardGroup {
                    GroupRow(title: L("Keep messages")) {
                        Picker(L("Keep messages"), selection: $days) {
                            Text(L("Forever")).tag(0)
                            Text(L("30 days")).tag(30)
                            Text(L("90 days")).tag(90)
                            Text(L("1 year")).tag(365)
                        }
                        .labelsHidden()
                        .onChange(of: days) { session.applyRetention() }
                    }
                    Button(role: .destructive) { confirmClear = true } label: {
                        GroupRow(title: L("Clear local history"), titleColor: BeepTheme.danger) { EmptyView() }
                    }
                    .disabled(session.indexing || session.local == nil)
                    .alert(L("Permanently clear local history?"), isPresented: $confirmClear) {
                        Button(L("Cancel"), role: .cancel) {}
                        Button(L("Delete"), role: .destructive) { session.applyRetention(clearAll: true) }
                    }
                }

                SectionLabel(text: L("Server"))
                CardGroup {
                    GroupRow(title: L("Address")) {
                        Text(AppConfig.displayHost)
                            .font(.system(size: 14, design: .monospaced))
                    }
                }
                Text(L("Unpair to change the server."))
                    .font(.system(size: 13))
                    .foregroundStyle(BeepTheme.graySubtle)
                    .padding(.horizontal, 8)
                    .padding(.top, 8)

                Text("Beep Up · v\(AppConfig.appVersion)")
                    .font(.system(size: 13))
                    .foregroundStyle(BeepTheme.graySubtle)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 22)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(BeepTheme.sheetBackground)
        .navigationTitle(L("Settings"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var languageDisplayName: String {
        switch language.language {
        case .system: return L("System")
        case .zhHans: return "中文"
        case .en: return "English"
        }
    }
}
