import SwiftUI

/// Where you keep the running list of reel links: add new ones by pasting
/// a URL, delete ones you're done with, and see download status.
struct ManageReelsView: View {
    @State private var reels: [Reel] = []
    @State private var isShowingAddSheet = false
    @State private var errorMessage: String?
    @State private var hasLoadedOnce = false

    var body: some View {
        NavigationStack {
            Group {
                if !hasLoadedOnce {
                    ProgressView()
                } else if reels.isEmpty && errorMessage == nil {
                    emptyState
                } else {
                    List {
                        if let errorMessage {
                            Label(errorMessage, systemImage: "wifi.exclamationmark")
                                .foregroundStyle(.red)
                                .listRowSeparator(.hidden)
                        }
                        ForEach(reels) { reel in
                            ReelCard(reel: reel, onRetry: { await retry(reel) })
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        }
                        .onDelete(perform: delete)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Your Reels")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptic.light()
                        isShowingAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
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

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "sparkles.tv")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)
            Text("No reels yet")
                .font(.headline)
            Text("Tap + and paste an Instagram or YouTube link to get started.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Button {
                isShowingAddSheet = true
            } label: {
                Label("Add a Reel", systemImage: "plus")
                    .bold()
                    .padding(.horizontal, 20).padding(.vertical, 10)
                    .background(Color.sunrise, in: Capsule())
                    .foregroundStyle(.white)
            }
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func load() async {
        do {
            reels = try await ReelsAPI.shared.fetchReels().sorted { $0.addedAt > $1.addedAt }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        hasLoadedOnce = true
    }

    private func add(_ url: String) async {
        do {
            _ = try await ReelsAPI.shared.addReel(urlString: url)
            Haptic.success()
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
        Haptic.impact(.rigid)
        Task {
            for reel in toDelete {
                try? await ReelsAPI.shared.deleteReel(id: reel.id)
            }
        }
    }
}

private struct ReelCard: View {
    let reel: Reel
    let onRetry: () async -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(ReelSource.color(for: reel.source).opacity(0.15))
                Image(systemName: ReelSource.icon(for: reel.source))
                    .foregroundStyle(ReelSource.color(for: reel.source))
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text(reel.title ?? reel.url)
                    .font(.subheadline).bold()
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Image(systemName: ReelStatus.icon(for: reel.status))
                        .font(.caption2)
                    Text(reel.status == "failed" ? (reel.error ?? "Failed") : ReelStatus.label(for: reel.status))
                        .font(.caption)
                        .lineLimit(1)
                }
                .foregroundStyle(ReelStatus.color(for: reel.status))
            }

            Spacer(minLength: 8)

            if reel.status == "downloading" {
                ProgressView().controlSize(.small)
            } else if reel.status == "failed" {
                Button("Retry") { Task { await onRetry() } }
                    .font(.caption).bold()
                    .buttonStyle(.bordered)
                    .tint(.sunrise)
            }
        }
        .padding(12)
        .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
