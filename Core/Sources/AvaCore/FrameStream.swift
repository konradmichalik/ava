import Accelerate
import AVFoundation
import CoreImage
import CoreImage.CIFilterBuiltins

/// Decodes the trimmed range and hands out rendered frames one at a time, so memory does not grow with the clip.
/// Every `forEach` call decodes on its own: decoding is cheap next to AV1 encoding, and formats need no shared buffer.
public struct FrameStream: FrameSource {
    let url: URL
    let geometry: OutputGeometry
    let orientation: CGImagePropertyOrientation
    public let timeline: FrameTimeline
    public let hasAlpha: Bool
    /// Bounce re-decodes the interior backwards in chunks of this size, the only frames held at once.
    /// A variable only so tests can force several chunks on a short clip.
    var reverseChunkBytes = 64 << 20
    public var width: Int { geometry.outputWidth }
    public var height: Int { geometry.outputHeight }

    /// `range` overrides the trim, used for estimate samples.
    public static func prepare(from url: URL, settings: ConversionSettings, range: ClosedRange<Double>? = nil) async throws -> FrameStream {
        let info = try await VideoInfo.load(from: url)
        let bounds = range ?? settings.range(duration: info.duration)
        let start = max(bounds.lowerBound, 0)
        return FrameStream(
            url: url,
            geometry: OutputGeometry(sourceSize: info.size, crop: settings.crop, targetWidth: settings.targetWidth),
            orientation: info.orientation,
            timeline: FrameTimeline(range: start...max(min(bounds.upperBound, info.duration), start), settings: settings),
            hasAlpha: info.hasAlpha
        )
    }

    /// Frames arrive in timeline order, so bounce delivers the reversed interior after the forward pass.
    func forEach(_ body: (RGBAFrame, FrameTimeline.Entry) throws -> Void) async throws {
        let asset = AVURLAsset(url: url)
        guard let track = try await asset.loadTracks(withMediaType: .video).first else { throw EncodingError.noFrames }
        let renderer = FrameRenderer(geometry: geometry, orientation: orientation, hasAlpha: hasAlpha)
        let times = timeline.sourceTimes
        var position = 0
        func deliver(_ frame: RGBAFrame) throws {
            try body(frame, timeline.entries[position])
            position += 1
        }

        try Self.decode(asset: asset, track: track, times: times[...], renderer: renderer, onFrame: deliver)
        guard timeline.entries.count > times.count else { return }

        let chunk = max(1, reverseChunkBytes / (width * height * 4))
        var upper = times.count - 1
        while upper > 1 {
            let lower = max(1, upper - chunk)
            var frames: [RGBAFrame] = []
            try Self.decode(asset: asset, track: track, times: times[lower..<upper], renderer: renderer) { frames.append($0) }
            for frame in frames.reversed() {
                try deliver(frame)
            }
            upper = lower
        }
    }

    /// Sequential decode; each wanted time takes the latest frame shown at that moment.
    private static func decode(
        asset: AVAsset,
        track: AVAssetTrack,
        times: ArraySlice<Double>,
        renderer: FrameRenderer,
        onFrame: (RGBAFrame) throws -> Void
    ) throws {
        guard let first = times.first, let last = times.last else { return }
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        ])
        output.alwaysCopiesSampleData = false
        reader.add(output)
        reader.timeRange = CMTimeRange(
            start: CMTime(seconds: first, preferredTimescale: 600),
            end: CMTime(seconds: last + 1, preferredTimescale: 600)
        )
        guard reader.startReading() else { throw reader.error ?? EncodingError.noFrames }
        defer { reader.cancelReading() }

        var emitted = 0
        var shown: (buffer: CVPixelBuffer, frame: RGBAFrame?)?
        let tolerance = 0.001

        func emit(upTo time: Double) throws {
            guard let current = shown else { return }
            while emitted < times.count, times[times.startIndex + emitted] < time - tolerance {
                let frame = current.frame ?? renderer.render(current.buffer)
                shown = (current.buffer, frame)
                emitted += 1
                try onFrame(frame)
            }
        }

        while emitted < times.count, let sample = output.copyNextSampleBuffer() {
            try Task.checkCancellation()
            guard let buffer = CMSampleBufferGetImageBuffer(sample) else { continue }
            try emit(upTo: CMSampleBufferGetPresentationTimeStamp(sample).seconds)
            shown = (buffer, nil)
        }
        try emit(upTo: .infinity)
        if let error = reader.error { throw error }
        guard emitted > 0 else { throw EncodingError.noFrames }
    }
}

/// Core Image render path for one pixel buffer.
struct FrameRenderer {
    let geometry: OutputGeometry
    let orientation: CGImagePropertyOrientation
    /// Taken from the source track: only then do frames carry transparency worth unpremultiplying.
    let hasAlpha: Bool
    private let context = CIContext(options: [.cacheIntermediates: false])
    private let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

    init(geometry: OutputGeometry, orientation: CGImagePropertyOrientation, hasAlpha: Bool) {
        self.geometry = geometry
        self.orientation = orientation
        self.hasAlpha = hasAlpha
    }

    func render(_ buffer: CVPixelBuffer) -> RGBAFrame {
        let oriented = CIImage(cvPixelBuffer: buffer).oriented(orientation)
        let crop = geometry.cropPixels.offsetBy(dx: oriented.extent.minX, dy: oriented.extent.minY)
        // Clamped, so Lanczos samples edge pixels instead of transparent black at the borders.
        let cropped = oriented.cropped(to: crop)
            .clampedToExtent()
            .transformed(by: CGAffineTransform(translationX: -crop.minX, y: -crop.minY))

        let scale = CIFilter.lanczosScaleTransform()
        scale.inputImage = cropped
        scale.scale = Float(Double(geometry.outputHeight) / crop.height)
        scale.aspectRatio = Float((Double(geometry.outputWidth) / crop.width) / (Double(geometry.outputHeight) / crop.height))
        let image = scale.outputImage ?? cropped

        let width = geometry.outputWidth
        let height = geometry.outputHeight
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        pixels.withUnsafeMutableBytes { raw in
            guard let base = raw.baseAddress else { return }
            context.render(
                image, toBitmap: base, rowBytes: width * 4,
                bounds: CGRect(x: 0, y: 0, width: width, height: height),
                format: .RGBA8, colorSpace: colorSpace
            )
        }
        if hasAlpha {
            Self.unpremultiply(&pixels, width: width, height: height)
        }
        return RGBAFrame(width: width, height: height, pixels: pixels)
    }

    /// Core Image renders premultiplied; all three encoders expect straight alpha.
    private static func unpremultiply(_ pixels: inout [UInt8], width: Int, height: Int) {
        pixels.withUnsafeMutableBytes { raw in
            var buffer = vImage_Buffer(data: raw.baseAddress, height: vImagePixelCount(height),
                                       width: vImagePixelCount(width), rowBytes: width * 4)
            _ = vImageUnpremultiplyData_RGBA8888(&buffer, &buffer, vImage_Flags(kvImageNoFlags))
        }
    }
}
