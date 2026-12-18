import Foundation
import Synchronization

/// Entry points shared by the app and the CLI. Frames are decoded once, formats encode in parallel.
public enum Converter {
    /// Share of the export progress spent decoding. The rest belongs to the slowest encoder.
    public static let decodeShare = 0.2

    /// Final export. Progress runs 0...1: the first `decodeShare` is decoding, the rest the slowest encoder.
    public static func export(
        url: URL,
        settings: ConversionSettings,
        formats: [OutputFormat: FormatSettings],
        progress: @escaping @Sendable (Double) -> Void = { _ in }
    ) async throws -> [OutputFormat: Data] {
        let sequence = try await FrameExtractor.extract(from: url, settings: settings) { progress($0 * decodeShare) }
        let tracker = ProgressTracker(formats: Array(formats.keys)) { progress(decodeShare + $0 * (1 - decodeShare)) }
        return try await encodeAll(sequence, formats: formats, loop: settings.loop, draft: false, tracker: tracker)
    }

    /// Size estimate per format from a draft encode of a short sample.
    public static func estimate(
        url: URL,
        settings: ConversionSettings,
        formats: [OutputFormat: FormatSettings],
        duration: Double
    ) async throws -> [OutputFormat: Int] {
        let range = settings.range(duration: duration)
        let sample = SizeEstimator.sampleRange(start: range.lowerBound, end: range.upperBound)
        let sequence = try await FrameExtractor.extract(from: url, settings: settings, range: sample.start...sample.end)
        let total = FrameTimeline(range: range, settings: settings).entries.count
        let encoded = try await encodeAll(sequence, formats: formats, loop: settings.loop, draft: true, tracker: nil)
        return encoded.mapValues {
            SizeEstimator.extrapolate(sampleBytes: $0.count, sampleFrames: sequence.timeline.entries.count, totalFrames: total)
        }
    }

    /// The estimate sample at final settings, to judge artifacts before exporting.
    public static func preview(
        url: URL,
        settings: ConversionSettings,
        format: OutputFormat,
        formatSettings: FormatSettings,
        duration: Double
    ) async throws -> Data {
        let range = settings.range(duration: duration)
        let sample = SizeEstimator.sampleRange(start: range.lowerBound, end: range.upperBound)
        let sequence = try await FrameExtractor.extract(from: url, settings: settings, range: sample.start...sample.end)
        return try Encoding.encode(frames: sequence, format: format, settings: formatSettings, loop: .forever, draft: false)
    }

    private static func encodeAll(
        _ sequence: FrameSequence,
        formats: [OutputFormat: FormatSettings],
        loop: LoopCount,
        draft: Bool,
        tracker: ProgressTracker?
    ) async throws -> [OutputFormat: Data] {
        try await withThrowingTaskGroup(of: (OutputFormat, Data).self) { group in
            for (format, formatSettings) in formats {
                group.addTask {
                    let data = try Encoding.encode(
                        frames: sequence, format: format, settings: formatSettings, loop: loop, draft: draft
                    ) { tracker?.update(format, $0) }
                    return (format, data)
                }
            }
            var results: [OutputFormat: Data] = [:]
            for try await (format, data) in group {
                results[format] = data
            }
            return results
        }
    }
}

/// Reports the slowest format's progress, since that decides when the export is done.
final class ProgressTracker: Sendable {
    private let state: Mutex<[OutputFormat: Double]>
    private let report: @Sendable (Double) -> Void

    init(formats: [OutputFormat], report: @escaping @Sendable (Double) -> Void) {
        state = Mutex(Dictionary(uniqueKeysWithValues: formats.map { ($0, 0) }))
        self.report = report
    }

    func update(_ format: OutputFormat, _ value: Double) {
        let slowest = state.withLock { values in
            values[format] = value
            return values.values.min() ?? value
        }
        report(slowest)
    }
}
