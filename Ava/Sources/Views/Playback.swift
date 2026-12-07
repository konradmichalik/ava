import AVFoundation

/// Owns the preview player, so the video, the play button and the playhead share one clock.
@MainActor
final class Playback: ObservableObject {
    /// `nonisolated(unsafe)` only so the nonisolated `deinit` can remove the observer; all other use is on the main actor.
    nonisolated(unsafe) let player = AVQueuePlayer()
    @Published private(set) var isPlaying = false
    /// Source seconds of the frame on screen.
    @Published private(set) var time: Double = 0
    /// Counts user toggles, so the stage can flash the new state without reacting to loading or autoplay.
    @Published private(set) var toggles = 0

    private(set) var isScrubbing = false
    private var looper: AVPlayerLooper?
    /// AVPlayer requires every periodic observer to be removed again.
    nonisolated(unsafe) private var timeObserver: Any?
    private var current: (url: URL, range: ClosedRange<Double>)?

    init() {
        player.isMuted = true
        timeObserver = player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 20), queue: .main) { [weak self] time in
            // While the looper swaps items the time can be invalid, which would put NaN into the playhead.
            guard time.isNumeric else { return }
            MainActor.assumeIsolated { self?.time = time.seconds }
        }
    }

    deinit {
        if let timeObserver {
            player.removeTimeObserver(timeObserver)
        }
    }

    /// Loops the range. A new range keeps playing or paused as before; the first load follows `autoplay`.
    func load(url: URL, range: ClosedRange<Double>, autoplay: Bool) {
        guard !isScrubbing, current?.url != url || current?.range != range else { return }
        let shouldPlay = current == nil ? autoplay : isPlaying
        install(url: url, range: range)
        time = range.lowerBound
        if shouldPlay {
            play()
        } else {
            pause()
        }
    }

    /// Shows the frame under a trim handle. The looper clamps seeks to its range, so the first call swaps in
    /// the whole video once; the trim range returns in `endScrub`. `isPlaying` stays as the user left it.
    func scrub(url: URL, duration: Double, to seconds: Double) {
        if !isScrubbing {
            isScrubbing = true
            install(url: url, range: 0...duration)
            player.pause()
        }
        time = seconds
        let tolerance = CMTime(seconds: 0.05, preferredTimescale: 600)
        player.seek(to: CMTime(seconds: seconds, preferredTimescale: 600), toleranceBefore: tolerance, toleranceAfter: tolerance)
    }

    /// Jumps to a source second inside the trim range, keeping play or pause as the user left it.
    func seek(to seconds: Double) {
        guard !isScrubbing else { return }
        time = seconds
        let tolerance = CMTime(seconds: 0.05, preferredTimescale: 600)
        player.seek(to: CMTime(seconds: seconds, preferredTimescale: 600), toleranceBefore: tolerance, toleranceAfter: tolerance)
    }

    func endScrub(url: URL, range: ClosedRange<Double>) {
        guard isScrubbing else { return }
        isScrubbing = false
        install(url: url, range: range)
        time = range.lowerBound
        if isPlaying {
            play()
        } else {
            pause()
        }
    }

    func setSpeed(_ speed: Double) {
        player.defaultRate = Float(speed)
        if isPlaying {
            player.rate = Float(speed)
        }
    }

    func toggle() {
        toggles += 1
        if isPlaying {
            pause()
        } else {
            play()
        }
    }

    private func install(url: URL, range: ClosedRange<Double>) {
        current = (url, range)
        looper?.disableLooping()
        player.removeAllItems()
        let timeRange = CMTimeRange(
            start: CMTime(seconds: range.lowerBound, preferredTimescale: 600),
            end: CMTime(seconds: range.upperBound, preferredTimescale: 600)
        )
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url), timeRange: timeRange)
    }

    private func play() {
        player.play()
        isPlaying = true
    }

    private func pause() {
        player.pause()
        isPlaying = false
    }
}
