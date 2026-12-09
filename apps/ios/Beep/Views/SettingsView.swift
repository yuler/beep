import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var session: AppSession
    @EnvironmentObject private var appearance: AppearanceManager
    @EnvironmentObject private var language: LanguageManager
    @State private var server = AppConfig.apiBaseURL.absoluteString
    @State private var confirmDisconnect = false

    var body: some View {
        NavigationStack {
            Form {
                Section(String(localized: "Channel")) {
                    LabeledContent(String(localized: "Status")) {
                        Text(session.isPaired ? String(localized: "Paired") : String(localized: "Not paired"))
                            .foregroundStyle(session.isPaired ? BeepTheme.success : BeepTheme.gray)
                    }
                    if let channel = session.channel {
                        LabeledContent(String(localized: "Name"), value: channel.name)
                        LabeledContent(String(localized: "Last seen"), value: channel.lastSeenAt ?? String(localized: "Never"))
                        LabeledContent(String(localized: "APNs")) {
                            Text(channel.deviceTokenRegistered == true ? String(localized: "Registered") : String(localized: "Missing"))
                        }
                    }
                    Button(String(localized: "Enable notifications")) {
                        Task { await session.requestNotificationPermissionAndRegister() }
                    }
                    if let pushError = session.lastPushError {
                        Text(pushError).font(.footnote).foregroundStyle(BeepTheme.danger)
                    }
                }

                Section(String(localized: "Server")) {
                    TextField("https://beep.yuler.cc", text: $server)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button(String(localized: "Save")) {
                        if let url = URL(string: server.trimmingCharacters(in: .whitespacesAndNewlines)) {
                            AppConfig.apiBaseURL = url
                            session.refreshAPIBase()
                            Task { await session.bootstrap() }
                        }
                    }
                }

                Section(String(localized: "Appearance")) {
                    Picker(String(localized: "Theme"), selection: $appearance.mode) {
                        Text(String(localized: "System")).tag(AppThemeMode.system)
                        Text(String(localized: "Light")).tag(AppThemeMode.light)
                        Text(String(localized: "Dark")).tag(AppThemeMode.dark)
                    }
                    Picker(String(localized: "Language"), selection: $language.language) {
                        Text(String(localized: "System")).tag(AppLanguage.system)
                        Text("English").tag(AppLanguage.en)
                        Text("中文").tag(AppLanguage.zhHans)
                    }
                }

                Section {
                    Button(String(localized: "Disconnect"), role: .destructive) {
                        confirmDisconnect = true
                    }
                }
            }
            .navigationTitle(String(localized: "Settings"))
            .confirmationDialog(
                String(localized: "Disconnect this iPhone?"),
                isPresented: $confirmDisconnect,
                titleVisibility: .visible
            ) {
                Button(String(localized: "Disconnect"), role: .destructive) {
                    Task { await session.disconnect() }
                }
                Button(String(localized: "Cancel"), role: .cancel) {}
            }
        }
    }
}
