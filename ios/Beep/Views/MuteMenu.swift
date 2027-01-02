import SwiftUI

extension AppSession {
    func refreshMutes() async {
        guard let token = channelToken, !updatingMute else { return }
        let revision = muteRevision
        do {
            let values = try await api.fetchMutes(channelToken: token)
            guard isCurrentSession(token), revision == muteRevision else { return }
            mutes = values
        } catch {
            if isCurrentSession(token) { _ = handleUnauthorized(error) }
        }
    }

    func setMute(_ source: String, expiry: String?) async {
        guard let token = channelToken, !updatingMute else { return }
        updatingMute = true
        muteRevision += 1
        defer { if channelToken == token { updatingMute = false } }
        do {
            try await api.setMute(channelToken: token, source: source, expiry: expiry)
            guard isCurrentSession(token) else { return }
            mutes[source] = expiry
        } catch {
            guard isCurrentSession(token) else { return }
            if !handleUnauthorized(error) { errorMessage = error.localizedDescription }
        }
    }
}

struct MuteMenu: View {
    @EnvironmentObject private var session: AppSession
    let source: String

    var body: some View {
        let muted = session.mutes[source] != nil
        Menu {
            if muted {
                Button(L("Unmute")) { change(nil) }
            } else {
                Button(L("For 1 hour")) { change(Date().addingTimeInterval(3600).ISO8601Format()) }
                Button(L("For 8 hours")) { change(Date().addingTimeInterval(28800).ISO8601Format()) }
                Button(L("Until tomorrow")) {
                    if let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date()) {
                        change(Calendar.current.startOfDay(for: tomorrow).ISO8601Format())
                    }
                }
                Button(L("Forever")) { change("forever") }
            }
        } label: {
            Label(muted ? L("Unmute") : L("Mute source"), systemImage: muted ? "bell.slash" : "bell")
                .font(.subheadline)
                .frame(minHeight: 44)
        }
        .disabled(session.updatingMute)
    }

    private func change(_ expiry: String?) {
        Task { await session.setMute(source, expiry: expiry) }
    }
}
