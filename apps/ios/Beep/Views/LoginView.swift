import SwiftUI

/// Device-authorization login. The brand sits on a soft wash; the actions live in a glass panel.
struct LoginView: View {
    @EnvironmentObject private var session: AppSession

    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                stops: [.init(color: BeepTheme.wash, location: 0), .init(color: BeepTheme.ground, location: 0.62)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 10) {
                Image(systemName: "bell")
                    .font(.system(size: 44, weight: .light))
                    .foregroundStyle(BeepTheme.ink)
                Text("Beep Up")
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(BeepTheme.ink)
                Text(L("Never miss a beep"))
                    .font(.system(size: 13))
                    .foregroundStyle(BeepTheme.gray)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.top, 110)

            panel
                .padding(.horizontal, 18)
                .padding(.top, 20)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity)
                .glassEffect(.regular, in: .rect(cornerRadius: 34))
                .padding(.horizontal, 10)
                .padding(.bottom, 8)
        }
    }

    @ViewBuilder
    private var panel: some View {
        if let pairing = session.pairing {
            WaitingPanel(pairing: pairing)
        } else if session.signOutReason == .removed {
            RemovedPanel()
        } else {
            IdlePanel()
        }
    }
}

private struct IdlePanel: View {
    @EnvironmentObject private var session: AppSession
    @State private var showsAdvanced = false
    @State private var server = AppConfig.apiBaseURL.absoluteString

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L("After you log in, this iPhone becomes one of your notification channels."))
                .font(.system(size: 13))
                .foregroundStyle(BeepTheme.gray)

            PairButton(title: L("Log in / pair this iPhone"))

            if showsAdvanced {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L("Server"))
                        .font(.system(size: 12))
                        .foregroundStyle(BeepTheme.graySubtle)
                    TextField("https://beep.yuler.cc", text: $server)
                        .font(.system(size: 14, design: .monospaced))
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(10)
                        .background(BeepTheme.ground, in: RoundedRectangle(cornerRadius: BeepTheme.controlRadius))
                        .overlay(RoundedRectangle(cornerRadius: BeepTheme.controlRadius).stroke(BeepTheme.line))
                        .onSubmit(saveServer)
                    Button(L("Save"), action: saveServer)
                        .buttonStyle(CapsuleButtonStyle(kind: .ghost, small: true))
                }
            } else {
                Button {
                    withAnimation(.snappy) { showsAdvanced = true }
                } label: {
                    Text(L("Advanced · server %@", AppConfig.displayHost))
                        .font(.system(size: 12))
                        .foregroundStyle(BeepTheme.graySubtle)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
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

private struct WaitingPanel: View {
    @EnvironmentObject private var session: AppSession
    let pairing: DeviceAuthorizationResponse
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(L("Approve on your phone or a signed-in computer"))
                .font(.system(size: 13))
                .foregroundStyle(BeepTheme.gray)
            Text(pairing.userCode)
                .font(.system(size: 28, weight: .medium, design: .monospaced))
                .tracking(2)
                .foregroundStyle(BeepTheme.ink)
                .textSelection(.enabled)
                .padding(.top, 6)
                .padding(.bottom, 2)
            Text(displayURI)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(BeepTheme.graySubtle)
                .textSelection(.enabled)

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
            .padding(.top, 14)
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
            .padding(.top, 14)

            Button(L("Cancel")) { session.cancelPairing() }
                .font(.system(size: 12))
                .foregroundStyle(BeepTheme.graySubtle)
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
                .padding(.top, 10)
        }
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

private struct RemovedPanel: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                StatusDot(color: BeepTheme.danger)
                Text(L("This device was removed. Please log in again."))
                    .font(.system(size: 13))
            }
            .foregroundStyle(BeepTheme.danger)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(BeepTheme.danger.opacity(0.12), in: RoundedRectangle(cornerRadius: BeepTheme.containerRadius))

            Text(L("This happens when the channel is deleted on the web or its token is revoked."))
                .font(.system(size: 13))
                .foregroundStyle(BeepTheme.gray)

            PairButton(title: L("Log in again"))
        }
    }
}
