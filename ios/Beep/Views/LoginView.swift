import SwiftUI

/// Centered device-authorization login with a non-dismissible pairing code sheet.
struct LoginView: View {
    @EnvironmentObject private var session: AppSession
    @State private var showsAdvanced = false
    @State private var server = AppConfig.apiBaseURL.absoluteString

    var body: some View {
        ZStack {
            BeepTheme.ground.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    Spacer(minLength: 80)

                    VStack(spacing: 10) {
                        Image(systemName: "bell")
                            .font(.system(size: 48, weight: .light))
                            .foregroundStyle(BeepTheme.ink)
                        Text("Beep Up")
                            .font(.system(size: 28, weight: .medium))
                            .foregroundStyle(BeepTheme.ink)
                        Text(L("Never miss a beep"))
                            .font(.system(size: 13))
                            .foregroundStyle(BeepTheme.gray)
                    }
                    .multilineTextAlignment(.center)

                    VStack(spacing: 12) {
                        if session.signOutReason == .removed {
                            removedContent
                        } else {
                            idleContent
                        }
                        advancedServer
                    }
                    .padding(.top, 28)

                    Spacer(minLength: 48)
                }
                .frame(maxWidth: .infinity)
                .containerRelativeFrame(.vertical, alignment: .center)
                .padding(.horizontal, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .sheet(isPresented: Binding(
            get: { session.pairing != nil },
            set: { if !$0 { session.cancelPairing() } }
        )) {
            if let pairing = session.pairing {
                PairingSheet(pairing: pairing)
            }
        }
    }

    @ViewBuilder
    private var idleContent: some View {
        Text(L("After you log in, this iPhone becomes one of your notification channels."))
            .font(.system(size: 13))
            .foregroundStyle(BeepTheme.gray)
            .multilineTextAlignment(.center)
            .padding(.bottom, 4)

        PairButton(title: L("Log in / pair this iPhone"))
    }

    @ViewBuilder
    private var removedContent: some View {
        HStack(spacing: 8) {
            StatusDot(color: BeepTheme.danger)
            Text(L("This device was removed. Please log in again."))
                .font(.system(size: 13))
        }
        .foregroundStyle(BeepTheme.danger)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(BeepTheme.danger.opacity(0.12), in: RoundedRectangle(cornerRadius: BeepTheme.noticeRadius))

        Text(L("Re-logging in will generate a new pairing code."))
            .font(.system(size: 13))
            .foregroundStyle(BeepTheme.gray)
            .multilineTextAlignment(.center)

        PairButton(title: L("Log in again"))
    }

    @ViewBuilder
    private var advancedServer: some View {
        if showsAdvanced {
            VStack(alignment: .leading, spacing: 10) {
                Text(L("Server"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(BeepTheme.graySubtle)
                    .padding(.horizontal, 4)
                TextField("https://beep.yuler.cc", text: $server)
                    .font(.system(size: 14, design: .monospaced))
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(BeepTheme.card, in: RoundedRectangle(cornerRadius: BeepTheme.noticeRadius))
                    .onSubmit(saveServer)
                HStack(spacing: 8) {
                    Button(L("Cancel")) {
                        server = AppConfig.apiBaseURL.absoluteString
                        withAnimation(.snappy) { showsAdvanced = false }
                    }
                    .buttonStyle(CapsuleButtonStyle(kind: .ghost, small: true))

                    Button(L("Save"), action: saveServer)
                        .buttonStyle(CapsuleButtonStyle(small: true))
                }
            }
            .padding(.top, 8)
        } else {
            Button {
                server = AppConfig.apiBaseURL.absoluteString
                withAnimation(.snappy) { showsAdvanced = true }
            } label: {
                Text(L("Advanced · server %@", AppConfig.displayHost))
                    .font(.system(size: 12))
                    .foregroundStyle(BeepTheme.graySubtle)
                    .padding(.top, 4)
            }
            .buttonStyle(.plain)
        }
    }

    private func saveServer() {
        let raw = server.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: raw), url.scheme != nil, url.host() != nil else {
            session.errorMessage = L("Enter a full URL, e.g. https://beep.yuler.cc")
            return
        }
        AppConfig.apiBaseURL = url
        session.refreshAPIBase()
        withAnimation(.snappy) { showsAdvanced = false }
    }
}

private struct PairButton: View {
    @EnvironmentObject private var session: AppSession
    let title: String

    var body: some View {
        Button {
            Task { await session.startPairing() }
        } label: {
            HStack(spacing: 8) {
                if session.isBusy { ProgressView().tint(BeepTheme.inkForeground) }
                Text(title)
            }
        }
        .buttonStyle(CapsuleButtonStyle())
        .disabled(session.isBusy)
    }
}

private struct PairingSheet: View {
    @EnvironmentObject private var session: AppSession
    let pairing: DeviceAuthorizationResponse
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(L("Pair this iPhone"))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(BeepTheme.ink)
                Spacer()
                Button {
                    session.cancelPairing()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(BeepTheme.gray)
                        .frame(width: 30, height: 30)
                        .background(BeepTheme.ink.opacity(0.09), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L("Cancel"))
            }
            .padding(.bottom, 14)

            Text(L("Approve on your phone or a signed-in computer"))
                .font(.system(size: 13))
                .foregroundStyle(BeepTheme.gray)

            VStack(spacing: 4) {
                Text(pairing.userCode)
                    .font(.system(size: 28, weight: .medium, design: .monospaced))
                    .tracking(2)
                    .foregroundStyle(BeepTheme.ink)
                    .textSelection(.enabled)
                Text(displayURI)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(BeepTheme.graySubtle)
                    .textSelection(.enabled)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .padding(.horizontal, 14)
            .background(BeepTheme.sheetCard, in: RoundedRectangle(cornerRadius: BeepTheme.cardRadius))
            .padding(.top, 18)
            .padding(.bottom, 14)

            HStack(spacing: 8) {
                Button {
                    session.openVerification()
                } label: {
                    Label(L("Open page"), systemImage: "globe")
                }
                .buttonStyle(CapsuleButtonStyle(small: true))

                Button {
                    session.copyVerificationLink()
                    copied = true
                } label: {
                    Label(copied ? L("Copied") : L("Copy link"), systemImage: copied ? "checkmark" : "doc.on.doc")
                }
                .buttonStyle(CapsuleButtonStyle(kind: .ghost, small: true, tint: copied ? BeepTheme.success : nil))
            }
            .task(id: copied) {
                guard copied else { return }
                try? await Task.sleep(for: .seconds(2))
                copied = false
            }

            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text(L("Waiting for approval…"))
                    .font(.system(size: 13))
                    .foregroundStyle(BeepTheme.gray)
                if let expires = session.pairingExpiresAt {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text(L("Expires in %@", countdown(until: expires, now: context.date)))
                            .font(.system(size: 12).monospacedDigit())
                            .foregroundStyle(BeepTheme.graySubtle)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 16)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 24)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.hidden)
        .interactiveDismissDisabled(true)
        .presentationBackground(BeepTheme.sheetBackground)
        .presentationCornerRadius(32)
    }

    private var displayURI: String {
        guard let url = URL(string: pairing.verificationUri), let host = url.host() else { return pairing.verificationUri }
        return host + url.path()
    }

    private func countdown(until date: Date, now: Date) -> String {
        let seconds = max(0, Int(date.timeIntervalSince(now)))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
