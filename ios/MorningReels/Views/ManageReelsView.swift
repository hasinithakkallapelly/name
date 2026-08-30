import SwiftUI

/// Where you keep the running list of reel links: add new ones by pasting
/// a URL, delete ones you're done with, and see download status.
struct ManageReelsView: View {
    @State private var reels: [Reel] = []
    @State private var isShowingAddSheet = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                if let errorMessage {
                    Text(errorMessage).foregroundStyle(.red)
                }
                ForEach(reels) { reel in
                    ReelRow(reel: reel, onRetry: { await retry(reel) })
                }
                .onDelete(perform: delete)
            }
            .navigationTitle("Your Reels")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .refreshable { await load() }
            .task { await load() }
            .sheet(isPresented: $isShowingAddSheet) {
                AddReelSheet { url in
                    await add(url)
                }
            }
        }
    }

    private func load() async {
        do {
            reels = try await ReelsAPI.shared.fetchReels().sorted { $0.addedAt > $1.addedAt }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func add(_ url: String) async {
        do {
            _ = try await ReelsAPI.shared.addReel(urlString: url)
            await load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func retry(_ reel: Reel) async {
        do {
            try await ReelsAPI.shared.retryReel(id: reel.id)
            await load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func delete(at offsets: IndexSet) {
        let toDelete = offsets.map { reels[$0] }
        reels.remove(atOffsets: offsets)
        Task {
            for reel in toDelete {
                try? await ReelsAPI.shared.deleteReel(id: reel.id)
            }
        }
    }
}

private struct ReelRow: View {
    let reel: Reel
    let onRetry: () async -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(reel.title ?? reel.url)
                .lineLimit(1)
            HStack(spacing: 8) {
                Label(reel.source, systemImage: sourceIcon)
                statusBadge
                if reel.status == "failed" {
                    Button("Retry") { Task { await onRetry() } }
                        .font(.caption)
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    private var sourceIcon: String {
        switch reel.source {
        case "instagram": return "camera"
        case "youtube": return "play.rectangle"
        default: return "link"
        }
    }

    @ViewBuilder
    private var statusBadge: some View {
        switch reel.status {
        case "ready":
            Label("Ready", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
        case "downloading":
            Label("Downloading…", systemImage: "arrow.down.circle").foregroundStyle(.blue)
        case "failed":
            Label(reel.error ?? "Failed", systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
        default:
            Label("Pending", systemImage: "clock").foregroundStyle(.gray)
        }
    }
}
