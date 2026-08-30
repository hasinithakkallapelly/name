import AVKit
import SwiftUI

/// Full-screen, auto-playing, looping video player for a single reel.
struct VideoPlayerView: View {
    let url: URL

    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?

    var body: some View {
        Group {
            if let player {
                VideoPlayer(player: player)
                    .onAppear { player.play() }
                    .onDisappear { player.pause() }
            } else {
                Color.black
                    .overlay(ProgressView().tint(.white))
            }
        }
        .ignoresSafeArea()
        .onAppear(perform: setUpPlayerIfNeeded)
    }

    private func setUpPlayerIfNeeded() {
        guard player == nil else { return }
        let item = AVPlayerItem(url: url)
        let queuePlayer = AVQueuePlayer()
        looper = AVPlayerLooper(player: queuePlayer, templateItem: item)
        player = queuePlayer
    }
}
