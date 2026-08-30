import SwiftUI

/// The morning "pop up" screen: a vertical swipe feed grouped into a few
/// sets of reels, pulled fresh from the backend each time it appears.
struct MorningFeedView: View {
    @State private var sets: [[Reel]] = []
    @State private var flatReels: [Reel] = []
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var currentIndex: Int? = 0

    var body: some View {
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
                feed
                topOverlay
            }
        }
        .task { await load() }
    }

    private var feed: some View {
        ScrollView(.vertical) {
            LazyVStack(spacing: 0) {
                ForEach(Array(flatReels.enumerated()), id: \.offset) { index, reel in
                    if let url = ReelsAPI.shared.videoURL(for: reel) {
                        VideoPlayerView(url: url)
                            .containerRelativeFrame([.horizontal, .vertical])
                            .overlay(alignment: .bottom) { captionOverlay(for: reel) }
                            .id(index)
                    }
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $currentIndex)
        .onChange(of: currentIndex) { _, _ in Haptic.light() }
        .ignoresSafeArea()
    }

    private var topOverlay: some View {
        VStack {
            HStack(spacing: 4) {
                ForEach(sets.indices, id: \.self) { setIdx in
                    Capsule()
                        .fill(setIdx == setIndex(forFlatIndex: currentIndex ?? 0) ? Color.white : Color.white.opacity(0.3))
                        .frame(height: 3)
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)

            HStack {
                Text("Set \(setIndex(forFlatIndex: currentIndex ?? 0) + 1) of \(sets.count)")
                    .font(.caption).bold()
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    Task { await load() }
                } label: {
                    Image(systemName: "arrow.clockwise.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
            .padding(.horizontal)

            Spacer()
        }
    }

    private func captionOverlay(for reel: Reel) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Spacer()
            HStack(spacing: 6) {
                Image(systemName: ReelSource.icon(for: reel.source))
                Text(ReelSource.label(for: reel.source))
            }
            .font(.caption).bold()
            .foregroundStyle(ReelSource.color(for: reel.source))

            if let title = reel.title {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.white)
                    .lineLimit(2)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [.clear, .black.opacity(0.65)],
                startPoint: .top, endPoint: .bottom
            )
        )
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
            currentIndex = 0
        } catch {
            loadError = error.localizedDescription
        }
        isLoading = false
    }
}
