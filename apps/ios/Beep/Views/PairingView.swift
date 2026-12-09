import SwiftUI

struct PairingView: View {
    @EnvironmentObject private var session: AppSession
    @State private var customServer = AppConfig.apiBaseURL.absoluteString

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Beep Up")
                        .font(.system(size: 28, weight: .medium))
                        .foregroundStyle(BeepTheme.ink)
                    Text(String(localized: "Pair this iPhone as a Beep notification channel. You’ll approve a short code in the browser."))
                        .font(.system(size: 14))
                        .foregroundStyle(BeepTheme.gray)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(String(localized: "Server"))
                            .font(.system(size: 13))
                            .foregroundStyle(BeepTheme.gray)
                        TextField("https://beep.yuler.cc", text: $customServer)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding(12)
                            .overlay(RoundedRectangle(cornerRadius: 2).stroke(BeepTheme.line))
                        Button(String(localized: "Save server")) {
                            if let url = URL(string: customServer.trimmingCharacters(in: .whitespacesAndNewlines)), !customServer.isEmpty {
                                AppConfig.apiBaseURL = url
                                session.refreshAPIBase()
                            }
                        }
                        .buttonStyle(.bordered)
                    }

                    if let pairing = session.pairing {
                        VStack(spacing: 12) {
                            Text(pairing.userCode)
                                .font(.system(size: 32, weight: .medium, design: .monospaced))
                                .foregroundStyle(BeepTheme.ink)
                            Text(String(localized: "Enter this code on the verification page, or open it directly."))
                                .font(.system(size: 14))
                                .foregroundStyle(BeepTheme.gray)
                            Button(String(localized: "Open verification")) {
                                session.openVerification()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(BeepTheme.ink)
                            Button(String(localized: "Cancel"), role: .cancel) {
                                session.cancelPairing()
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(BeepTheme.wash)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    } else {
                        Button {
                            Task { await session.startPairing() }
                        } label: {
                            HStack {
                                if session.isBusy { ProgressView() }
                                Text(String(localized: "Pair with Beep"))
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(BeepTheme.ink)
                        .disabled(session.isBusy)
                    }
                }
                .padding(20)
            }
            .background(Color(uiColor: .systemBackground))
            .navigationTitle("Beep")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
