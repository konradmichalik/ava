import Foundation
import Synchronization

/// Entry points shared by the app and the CLI. Every format decodes and encodes on its own, in parallel.
public enum Converter {
    /// Final export. Progress runs 0...1 and follows the slowest format.
    public static func export(
        url: URL,
        settings: ConversionSettings,
        formats: [OutputFormat: FormatSettings],
        progress: @escaping @Sendable (Double) -> Void = { _ in }
    ) async throws -> [OutputFormat: Data] {
        let stream = try await FrameStream.prepare(from: url, settings: settings)
        let tracker = ProgressTracker(formats: Array(formats.keys), report: progress)
        return try await encodeAll(stream, formats: formats, loop: settings.loop, draft: false, tracker: tracker)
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
        let stream = try await FrameStream.prepare(from: url, settings: settings, range: sample.start...sample.end)
        let total = FrameTimeline(range: range, settings: settings).entries.count
        let encoded = try await encodeAll(stream, formats: formats, loop: settings.loop, draft: true, tracker: nil)
        return encoded.mapValues {
            SizeEstimator.extrapolate(sampleBytes: $0.count, sampleFrames: stream.timeline.entries.count, totalFrames: total)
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
        let stream = try await FrameStream.prepare(from: url, settings: settings, range: sample.start...sample.end)
        return try await Encoding.encode(frames: stream, format: format, settings: formatSettings, loop: .forever, draft: false)
    }

    private static func encodeAll(
        _ stream: FrameStream,
        formats: [OutputFormat: FormatSettings],
        loop: LoopCount,
        draft: Bool,
        tracker: ProgressTracker?
    ) async throws -> [OutputFormat: Data] {
        try await withThrowingTaskGroup(of: (OutputFormat, Data).self) { group in
            for (format, formatSettings) in formats {
                group.addTask {
                    let data = try await Encoding.encode(
                        frames: stream, format: format, settings: formatSettings, loop: loop, draft: draft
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
