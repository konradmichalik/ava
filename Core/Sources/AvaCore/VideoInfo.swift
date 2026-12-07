import AVFoundation
import ImageIO

/// What the UI and the extractor need to know about a video before decoding it.
public struct VideoInfo: Equatable, Sendable {
    public let duration: Double
    /// Display size, rotation already applied.
    public let size: CGSize
    /// Nominal frames per second of the video track, 0 when the file does not say.
    public let frameRate: Double
    let orientation: CGImagePropertyOrientation

    public static func load(from url: URL) async throws -> VideoInfo {
        let asset = AVURLAsset(url: url)
        guard let track = try await asset.loadTracks(withMediaType: .video).first else {
            throw CocoaError(.fileReadCorruptFile, userInfo: [NSLocalizedDescriptionKey: "The file contains no video track."])
        }
        let (duration, naturalSize, transform, frameRate) = try await (
            asset.load(.duration),
            track.load(.naturalSize),
            track.load(.preferredTransform),
            track.load(.nominalFrameRate)
        )
        let orientation = Self.orientation(for: transform)
        let rotated = [.left, .right].contains(orientation)
        return VideoInfo(
            duration: duration.seconds,
            size: rotated ? CGSize(width: naturalSize.height, height: naturalSize.width) : naturalSize,
            frameRate: Double(frameRate),
            orientation: orientation
        )
    }

    /// Recorded rotation as an EXIF orientation, which Core Image applies with `oriented(_:)`.
    static func orientation(for transform: CGAffineTransform) -> CGImagePropertyOrientation {
        // Recorded matrices carry rounding noise (6.1e-17 instead of 0), so snap the angle to a quarter turn.
        let quarterTurns = Int((atan2(transform.b, transform.a) / (.pi / 2)).rounded())
        switch quarterTurns {
        case 1: return .right
        case -1: return .left
        case 2, -2: return .down
        default: return .up
        }
    }
}
