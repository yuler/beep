import AuthenticationServices
import UIKit

extension AppSession {
    // MARK: - Pairing

    func startPairing() async {
        errorMessage = nil
        signOutReason = nil
        isBusy = true
        defer { isBusy = false }
        refreshAPIBase()
        do {
            let auth = try await api.createAuthorization(channelName: UIDevice.current.name)
            pairing = auth
            pairingExpiresAt = Date().addingTimeInterval(TimeInterval(auth.expiresIn))
            startPolling(deviceCode: auth.deviceCode, interval: auth.interval)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Opens the verification page in an in-app Safari sheet sharing Safari cookies.
    /// Background polling auto-dismisses the sheet as soon as approval completes.
    func openVerification() {
        guard let raw = pairing?.verificationUriComplete, let url = URL(string: raw) else { return }
        webAuthSession?.cancel()
        let authSession = ASWebAuthenticationSession(
            url: url,
            callback: .customScheme("beep")
        ) { [weak self] _, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.webAuthSession = nil
                if let code = self.pairing?.deviceCode {
                    await self.pollOnce(deviceCode: code)
                }
            }
        }
        authSession.presentationContextProvider = webAuthContextProvider
        authSession.prefersEphemeralWebBrowserSession = false
        webAuthSession = authSession
        authSession.start()
    }

    /// Link for a desktop browser that is already signed in.
    func copyVerificationLink() {
        UIPasteboard.general.string = pairing?.verificationUriComplete
    }

    func cancelPairing() {
        pollTask?.cancel()
        pollTask = nil
        webAuthSession?.cancel()
        webAuthSession = nil
        pairing = nil
        pairingExpiresAt = nil
    }

    private func startPolling(deviceCode: String, interval: Int) {
        pollTask?.cancel()
        pollTask = Task { [weak self] in
            self?.polling.start(interval: interval)
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(self?.polling.delay ?? 5))
                guard let self, !Task.isCancelled, self.pairing != nil else { return }
                await self.pollOnce(deviceCode: deviceCode)
            }
        }
    }

    private func pollOnce(deviceCode: String) async {
        guard pairing?.deviceCode == deviceCode, pollingCode == nil else { return }
        pollingCode = deviceCode
        defer { pollingCode = nil }
        if let expires = pairingExpiresAt, Date() >= expires {
            cancelPairing()
            errorMessage = L("The code expired. Please try again.")
            return
        }
        do {
            let response = try await api.pollToken(deviceCode: deviceCode)
            guard pairing?.deviceCode == deviceCode else { return }
            if let err = response.error {
                if err == "authorization_pending" { return }
                if err == "slow_down" { polling.slowDown(); return }
                cancelPairing()
                errorMessage = response.errorDescription ?? err
                return
            }
            if let token = response.accessToken {
                cancelPairing()
                guard store.saveToken(token) else {
                    errorMessage = L("Could not save the pairing. Please try again.")
                    return
                }
                pairedAt = Date()
                inboxLoadState = .loading
                channelToken = token
                Task { await bootstrap() }
            }
        } catch {
            if pairing?.deviceCode == deviceCode { polling.slowDown() }
        }
    }

}

@MainActor
final class WebAuthPresentationContextProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)
            ?? UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first
                .map { ASPresentationAnchor(windowScene: $0) }
            ?? ASPresentationAnchor()
    }
}
