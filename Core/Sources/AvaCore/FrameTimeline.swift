import Foundation

/// Maps the trimmed source range onto output frames: fps resampling, speed and bounce.
/// Times are kept in whole milliseconds so durations always add up to the total.
public struct FrameTimeline: Equatable, Sendable {
    public struct Entry: Equatable, Sendable {
        /// Index into `sourceTimes`; bounce reuses forward frames instead of decoding them again.
        public let sourceIndex: Int
        public let ptsMs: Int
        public let durationMs: Int
    }

    public let sourceTimes: [Double]
    public let entries: [Entry]

    public init(range: ClosedRange<Double>, settings: ConversionSettings) {
        self.init(start: range.lowerBound, end: range.upperBound, fps: settings.fps, speed: settings.speed, bounce: settings.bounce)
    }

    public init(start: Double, end: Double, fps: Double, speed: Double, bounce: Bool) {
        let outputSeconds = max(end - start, 0) / speed
        let count = max(1, Int((outputSeconds * fps).rounded()))
        sourceTimes = (0..<count).map { start + Double($0) / fps * speed }

        var order = Array(0..<count)
        if bounce, count > 2 {
            order += (1..<(count - 1)).reversed()
        }
        let boundaries = (0...order.count).map { Int((Double($0) * 1000 / fps).rounded()) }
        entries = order.enumerated().map { position, sourceIndex in
            Entry(
                sourceIndex: sourceIndex,
                ptsMs: boundaries[position],
                durationMs: boundaries[position + 1] - boundaries[position]
            )
        }
    }
}
