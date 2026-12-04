import AVKit
import SwiftUI

/// Muted video that loops over the trimmed range at the chosen speed.
struct LoopingPlayerView: NSViewRepresentable {
    let url: URL
    let range: ClosedRange<Double>
    let speed: Double

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView()
        view.controlsStyle = .none
        view.videoGravity = .resizeAspect
        view.player = context.coordinator.player
        view.setAccessibilityLabel("Video preview")
        return view
    }

    func updateNSView(_ view: AVPlayerView, context: Context) {
        context.coordinator.configure(url: url, range: range, speed: speed)
    }

    @MainActor
    final class Coordinator {
        let player = AVQueuePlayer()
        private var looper: AVPlayerLooper?
        private var current: (url: URL, range: ClosedRange<Double>)?

        init() {
            player.isMuted = true
        }

        func configure(url: URL, range: ClosedRange<Double>, speed: Double) {
            player.defaultRate = Float(speed)
            if player.rate != 0 {
                player.rate = Float(speed)
            }
            guard current?.url != url || current?.range != range else { return }
            current = (url, range)
            looper?.disableLooping()
            player.removeAllItems()
            let timeRange = CMTimeRange(
                start: CMTime(seconds: range.lowerBound, preferredTimescale: 600),
                end: CMTime(seconds: range.upperBound, preferredTimescale: 600)
            )
            looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url), timeRange: timeRange)
            player.play()
        }
    }
}
