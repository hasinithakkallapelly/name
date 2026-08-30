import SwiftUI

/// The morning "pop up" screen: a vertical swipe feed grouped into a few
/// sets of reels, pulled fresh from the backend each time it appears.
struct MorningFeedView: View {
    @State private var sets: [[Reel]] = []
    @State private var flatReels: [Reel] = []
    @State private var isLoading = true
    @State private var loadError: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                if isLoading {
                    ProgressView("Loading your reels…")
                        .tint(.white)
                        .foregroundStyle(.white)
                } else if let loadError {
                    errorState(loadError)
                } else if flatReels.isEmpty {
                    emptyState
                } else {
                    ScrollView(.vertical) {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(flatReels.enumerated()), id: \.offset) { index, reel in
                                if let url = ReelsAPI.shared.videoURL(for: reel) {
                                    VideoPlayerView(url: url)
                                        .containerRelativeFrame([.horizontal, .vertical])
                                        .overlay(alignment: .topLeading) {
                                            setBadge(for: index).padding()
                                        }
                                }
                            }
                        }
                        .scrollTargetLayout()
                    }
                    .scrollTargetBehavior(.paging)
                    .ignoresSafeArea()
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await load() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .tint(.white)
                }
            }
        }
        .task { await load() }
    }

    private func setBadge(for flatIndex: Int) -> some View {
        let setNumber = setIndex(forFlatIndex: flatIndex) + 1
        return Text("Set \(setNumber) of \(sets.count)")
            .font(.caption).bold()
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(.black.opacity(0.5), in: Capsule())
            .foregroundStyle(.white)
    }

    private func setIndex(forFlatIndex flatIndex: Int) -> Int {
        var remaining = flatIndex
        for (setIdx, set) in sets.enumerated() {
            if remaining < set.count { return setIdx }
            remaining -= set.count
        }
        return max(sets.count - 1, 0)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.system(size: 40))
            Text("No reels ready yet.\nAdd some in the Manage tab.")
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.white)
    }

    private func errorState(_ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 40))
            Text("Couldn't reach the backend.\n\(message)")
                .multilineTextAlignment(.center)
            Text("Check the server address in Settings.")
                .font(.caption)
        }
        .foregroundStyle(.white)
        .padding()
    }

    private func load() async {
        isLoading = true
        loadError = nil
        do {
            sets = try await ReelsAPI.shared.fetchMorningSets()
            flatReels = sets.flatMap { $0 }
        } catch {
            loadError = error.localizedDescription
        }
        isLoading = false
    }
}
