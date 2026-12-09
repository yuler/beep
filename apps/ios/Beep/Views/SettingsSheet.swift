import SwiftUI

/// Appearance, language, system notification settings, server (read-only while logged in).
struct SettingsSheet: View {
    @EnvironmentObject private var appearance: AppearanceManager
    @EnvironmentObject private var language: LanguageManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    SectionLabel(text: L("Appearance"))
                    Segmented(
                        options: [(AppThemeMode.system, L("System")), (.light, L("Light")), (.dark, L("Dark"))],
                        selection: $appearance.mode
                    )

                    SectionLabel(text: L("Language"))
                    Segmented(
                        options: [(AppLanguage.system, L("System")), (.zhHans, "中文"), (.en, "English")],
                        selection: $language.language
                    )

                    SectionLabel(text: L("Notifications"))
                    CardGroup {
                        Button {
                            if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            GroupRow(title: L("System notification settings")) {
                                Image(systemName: "arrow.up.right")
                            }
                        }
                        .buttonStyle(.plain)
                    }

                    SectionLabel(text: L("Server"))
                    CardGroup {
                        GroupRow(title: L("Address")) {
                            Text(AppConfig.displayHost).font(.system(size: 13, design: .monospaced))
                        }
                    }
                    Text(L("Log out to change the server."))
                        .font(.system(size: 12))
                        .foregroundStyle(BeepTheme.graySubtle)

                    Text("Beep Up · v\(AppConfig.appVersion)")
                        .font(.system(size: 12))
                        .foregroundStyle(BeepTheme.graySubtle)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 20)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 8)
            }
            .navigationTitle(L("Settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
    }
}
