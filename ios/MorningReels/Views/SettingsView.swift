import SwiftUI

struct SettingsView: View {
    @State private var urlText: String = ReelsAPI.shared.baseURL.absoluteString
    @State private var connectionState: ConnectionState = .unknown

    private enum ConnectionState: Equatable {
        case unknown, checking, connected, failed(String)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Image(systemName: "sunrise.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(Color.sunrise)
                        VStack(alignment: .leading) {
                            Text("Morning Reels").font(.headline)
                            Text("Local, personal, no cloud.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(Color.clear)

                Section {
                    TextField("http://192.168.1.23:8787", text: $urlText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)

                    Button {
                        save()
                        Task { await testConnection() }
                    } label: {
                        Label("Save & Test Connection", systemImage: "checkmark.circle")
                    }

                    connectionRow
                } header: {
                    Text("Backend Server")
                } footer: {
                    Text("Your phone and the computer running the backend must be on the same WiFi network.")
                }
            }
            .navigationTitle("Settings")
            .task { await testConnection() }
        }
    }

    @ViewBuilder
    private var connectionRow: some View {
        switch connectionState {
        case .unknown:
            EmptyView()
        case .checking:
            Label("Checking…", systemImage: "hourglass")
                .foregroundStyle(.secondary)
        case .connected:
            Label("Connected", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .failed(let message):
            Label("Can't reach it: \(message)", systemImage: "xmark.octagon.fill")
                .foregroundStyle(.red)
        }
    }

    private func save() {
        guard let url = URL(string: urlText), url.scheme != nil, url.host != nil else { return }
        ReelsAPI.shared.baseURL = url
    }

    private func testConnection() async {
        connectionState = .checking
        do {
            _ = try await ReelsAPI.shared.fetchReels()
            connectionState = .connected
        } catch {
            connectionState = .failed(error.localizedDescription)
        }
    }
}
