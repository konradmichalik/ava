import Foundation

public enum EncodingError: LocalizedError, Equatable {
    case encoderUnavailable(OutputFormat)
    case failed(OutputFormat, String)
    case noFrames

    public var errorDescription: String? {
        switch self {
        case .encoderUnavailable(let format): "The \(format.displayName) encoder could not be created."
        case .failed(let format, let reason): "\(format.displayName) encoding failed: \(reason)"
        case .noFrames: "The selected range contains no frames."
        }
    }
}

/// One adapter per C encoder. Frames arrive in presentation order; `finish` is called exactly once.
protocol AnimatedEncoder {
    func add(_ frame: RGBAFrame, ptsMs: Int, durationMs: Int) throws
    func finish() throws -> Data
}

/// Rendered frames in timeline order. Each `forEach` call delivers the whole clip once.
protocol FrameSource: Sendable {
    var width: Int { get }
    var height: Int { get }
    var hasAlpha: Bool { get }
    var timeline: FrameTimeline { get }
    func forEach(_ body: (RGBAFrame, FrameTimeline.Entry) throws -> Void) async throws
}

public enum Encoding {
    /// Encodes the clip into one format. `draft` trades size for speed, used for estimates and previews.
    static func encode(
        frames source: some FrameSource,
        format: OutputFormat,
        settings: FormatSettings,
        loop: LoopCount,
        draft: Bool,
        progress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> Data {
        let encoder = try makeEncoder(format, source: source, settings: settings, loop: loop, draft: draft)
        let total = source.timeline.entries.count
        var added = 0
        try await source.forEach { frame, entry in
            try Task.checkCancellation()
            try encoder.add(frame, ptsMs: entry.ptsMs, durationMs: entry.durationMs)
            added += 1
            progress?(Double(added) / Double(total + 1))
        }
        guard added > 0 else { throw EncodingError.noFrames }
        let data = try encoder.finish()
        progress?(1)
        return data
    }

    private static func makeEncoder(
        _ format: OutputFormat,
        source: some FrameSource,
        settings: FormatSettings,
        loop: LoopCount,
        draft: Bool
    ) throws -> AnimatedEncoder {
        let width = source.width
        let height = source.height
        switch format {
        case .avif:
            return try AVIFAnimatedEncoder(
                width: width, height: height, settings: settings, loop: loop, hasAlpha: source.hasAlpha, draft: draft
            )
        case .webp:
            return try WebPAnimatedEncoder(width: width, height: height, settings: settings, loop: loop, draft: draft)
        case .gif:
            return try GIFAnimatedEncoder(width: width, height: height, settings: settings, loop: loop, draft: draft)
        }
    }
}
