import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            MorningFeedView()
                .tabItem { Label("Morning", systemImage: "sunrise.fill") }
                .tag(0)

            ManageReelsView()
                .tabItem { Label("Manage", systemImage: "list.bullet") }
                .tag(1)

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gear") }
                .tag(2)
        }
        .tint(.sunrise)
    }
}
