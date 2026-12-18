import Foundation

public enum EncodingError: LocalizedError, Equatable {
    case encoderUnavailable(OutputFormat)
    case failed(OutputFormat, String)
    case noFrames
    case tooLarge(neededBytes: Int, limitBytes: Int)

    public var errorDescription: String? {
        switch self {
        case .encoderUnavailable(let format): "The \(format.displayName) encoder could not be created."
        case .failed(let format, let reason): "\(format.displayName) encoding failed: \(reason)"
        case .noFrames: "The selected range contains no frames."
        case .tooLarge(let needed, let limit): Self.tooLargeMessage(needed: needed, limit: limit)
        }
    }

    private static func tooLargeMessage(needed: Int, limit: Int) -> String {
        let format = { (bytes: Int) in ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .memory) }
        return "The frames would need about \(format(needed)) of memory, this Mac allows \(format(limit)). "
            + "Shorten the trim or lower the width or frame rate."
    }
}

/// One adapter per C encoder. Frames arrive in presentation order; `finish` is called exactly once.
protocol AnimatedEncoder {
    func add(_ frame: RGBAFrame, ptsMs: Int, durationMs: Int) throws
    func finish() throws -> Data
}

public enum Encoding {
    /// Encodes the sequence into one format. `draft` trades size for speed, used for estimates and previews.
    public static func encode(
        frames sequence: FrameSequence,
        format: OutputFormat,
        settings: FormatSettings,
        loop: LoopCount,
        draft: Bool,
        progress: (@Sendable (Double) -> Void)? = nil
    ) throws -> Data {
        guard !sequence.frames.isEmpty else { throw EncodingError.noFrames }
        let encoder = try makeEncoder(format, sequence: sequence, settings: settings, loop: loop, draft: draft)
        let entries = sequence.timeline.entries
        for (index, entry) in entries.enumerated() {
            try Task.checkCancellation()
            try encoder.add(sequence.frames[entry.sourceIndex], ptsMs: entry.ptsMs, durationMs: entry.durationMs)
            progress?(Double(index + 1) / Double(entries.count + 1))
        }
        let data = try encoder.finish()
        progress?(1)
        return data
    }

    private static func makeEncoder(
        _ format: OutputFormat,
        sequence: FrameSequence,
        settings: FormatSettings,
        loop: LoopCount,
        draft: Bool
    ) throws -> AnimatedEncoder {
        let width = sequence.width
        let height = sequence.height
        switch format {
        case .avif:
            return try AVIFAnimatedEncoder(
                width: width, height: height, settings: settings, loop: loop, hasAlpha: sequence.hasAlpha, draft: draft
            )
        case .webp:
            return try WebPAnimatedEncoder(width: width, height: height, settings: settings, loop: loop, draft: draft)
        case .gif:
            return try GIFAnimatedEncoder(width: width, height: height, settings: settings, loop: loop, draft: draft)
        }
    }
}
