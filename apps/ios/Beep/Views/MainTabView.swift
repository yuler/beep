import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            InboxView()
                .tabItem { Label(String(localized: "Inbox"), systemImage: "bell") }
            SettingsView()
                .tabItem { Label(String(localized: "Settings"), systemImage: "gearshape") }
        }
        .tint(BeepTheme.ink)
    }
}
