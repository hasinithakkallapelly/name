import SwiftUI

struct SettingsView: View {
    @State private var urlText: String = ReelsAPI.shared.baseURL.absoluteString
    @State private var saved = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Backend Server") {
                    TextField("http://192.168.1.23:8787", text: $urlText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                    Text("Your phone and the computer running the backend must be on the same WiFi network.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Button("Save") {
                    if let url = URL(string: urlText) {
                        ReelsAPI.shared.baseURL = url
                        saved = true
                    }
                }

                if saved {
                    Text("Saved.").foregroundStyle(.green)
                }
            }
            .navigationTitle("Settings")
        }
    }
}
