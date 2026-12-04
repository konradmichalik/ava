import CoreGraphics
import Foundation

public enum ChromaSubsampling: String, CaseIterable, Codable, Sendable {
    case yuv420
    case yuv444
}

/// Per-format choices. `quality` is the one slider the UI shows; the rest only matters for AVIF.
public struct FormatSettings: Codable, Equatable, Sendable {
    public var enabled: Bool
    /// 0...100, mapped onto each encoder's own quality scale.
    public var quality: Double
    /// libavif speed 0...10 for the final export. Drafts always run at the fastest speed.
    public var avifSpeed: Int
    public var chroma: ChromaSubsampling
    public var bitDepth: Int

    public static func defaults(for format: OutputFormat) -> FormatSettings {
        switch format {
        case .avif: FormatSettings(enabled: true, quality: 60, avifSpeed: 6, chroma: .yuv420, bitDepth: 8)
        case .webp: FormatSettings(enabled: true, quality: 75, avifSpeed: 6, chroma: .yuv420, bitDepth: 8)
        case .gif: FormatSettings(enabled: false, quality: 90, avifSpeed: 6, chroma: .yuv420, bitDepth: 8)
        }
    }
}

/// The settings shared by all formats: what part of the video, at which size and pace.
public struct ConversionSettings: Codable, Equatable, Sendable {
    /// nil keeps the cropped source width.
    public var targetWidth: Int?
    public var fps: Double = 15
    public var speed: Double = 1
    public var bounce = false
    public var loop: LoopCount = .forever
    /// Source seconds; nil means the whole video.
    public var trim: ClosedRange<Double>?
    /// Normalized, top-left origin.
    public var crop = CGRect.fullFrame

    public init() {}

    /// The trim clamped to the video, or the whole video.
    public func range(duration: Double) -> ClosedRange<Double> {
        guard let trim else { return 0...duration }
        let start = min(max(trim.lowerBound, 0), duration)
        return start...max(min(trim.upperBound, duration), start)
    }
}

public extension CGRect {
    /// The whole frame in normalized coordinates, which means no crop.
    static let fullFrame = CGRect(x: 0, y: 0, width: 1, height: 1)
}

/// One output frame, sRGB, straight (not premultiplied) RGBA, rows packed without padding.
public struct RGBAFrame: Sendable {
    public let width: Int
    public let height: Int
    public let pixels: [UInt8]
    public let hasAlpha: Bool

    public init(width: Int, height: Int, pixels: [UInt8], hasAlpha: Bool) {
        self.width = width
        self.height = height
        self.pixels = pixels
        self.hasAlpha = hasAlpha
    }
}

/// Rendered frames plus the timeline that says when each is shown.
public struct FrameSequence: Sendable {
    public let frames: [RGBAFrame]
    public let timeline: FrameTimeline

    public init(frames: [RGBAFrame], timeline: FrameTimeline) {
        self.frames = frames
        self.timeline = timeline
    }

    public var width: Int { frames.first?.width ?? 0 }
    public var height: Int { frames.first?.height ?? 0 }
    public var hasAlpha: Bool { frames.contains(where: \.hasAlpha) }
}
