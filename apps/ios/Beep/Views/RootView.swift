import SwiftUI

struct RootView: View {
    @EnvironmentObject private var session: AppSession

    var body: some View {
        Group {
            if session.isPaired {
                MainTabView()
            } else {
                PairingView()
            }
        }
        .task {
            await session.bootstrap()
        }
        .alert("Error", isPresented: Binding(
            get: { session.errorMessage != nil },
            set: { if !$0 { session.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { session.errorMessage = nil }
        } message: {
            Text(session.errorMessage ?? "")
        }
        .onChange(of: session.pendingOpenURL) { _, url in
            if let url {
                UIApplication.shared.open(url)
                session.pendingOpenURL = nil
            }
        }
    }
}
