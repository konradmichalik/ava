import Accelerate
import AVFoundation
import CoreImage
import CoreImage.CIFilterBuiltins

/// Decodes the trimmed range once and renders every timeline frame: rotate, crop, scale, RGBA.
public enum FrameExtractor {
    /// `range` overrides the trim, used for estimate samples.
    public static func extract(
        from url: URL,
        settings: ConversionSettings,
        range: ClosedRange<Double>? = nil,
        progress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> FrameSequence {
        let info = try await VideoInfo.load(from: url)
        let bounds = range ?? settings.range(duration: info.duration)
        let start = max(bounds.lowerBound, 0)
        let timeline = FrameTimeline(range: start...max(min(bounds.upperBound, info.duration), start), settings: settings)
        let geometry = OutputGeometry(sourceSize: info.size, crop: settings.crop, targetWidth: settings.targetWidth)
        try FrameBudget.check(frames: timeline.sourceTimes.count, width: geometry.outputWidth, height: geometry.outputHeight)

        let asset = AVURLAsset(url: url)
        guard let track = try await asset.loadTracks(withMediaType: .video).first else { throw EncodingError.noFrames }
        let renderer = FrameRenderer(geometry: geometry, orientation: info.orientation)
        let frames = try decode(
            asset: asset, track: track, times: timeline.sourceTimes, renderer: renderer, progress: progress
        )
        return FrameSequence(frames: frames, timeline: timeline)
    }

    /// Sequential decode; each wanted time takes the latest frame shown at that moment.
    private static func decode(
        asset: AVAsset,
        track: AVAssetTrack,
        times: [Double],
        renderer: FrameRenderer,
        progress: (@Sendable (Double) -> Void)?
    ) throws -> [RGBAFrame] {
        guard let first = times.first, let last = times.last else { return [] }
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

        var frames: [RGBAFrame] = []
        frames.reserveCapacity(times.count)
        var shown: (buffer: CVPixelBuffer, frame: RGBAFrame?)?
        let tolerance = 0.001

        func emit(upTo time: Double) {
            guard let current = shown else { return }
            while frames.count < times.count, times[frames.count] < time - tolerance {
                let frame = current.frame ?? renderer.render(current.buffer)
                shown = (current.buffer, frame)
                frames.append(frame)
                progress?(Double(frames.count) / Double(times.count))
            }
        }

        while frames.count < times.count, let sample = output.copyNextSampleBuffer() {
            try Task.checkCancellation()
            guard let buffer = CMSampleBufferGetImageBuffer(sample) else { continue }
            let pts = CMSampleBufferGetPresentationTimeStamp(sample).seconds
            emit(upTo: pts)
            shown = (buffer, nil)
        }
        emit(upTo: .infinity)
        if let error = reader.error { throw error }
        guard !frames.isEmpty else { throw EncodingError.noFrames }
        return frames
    }
}

/// Core Image render path for one pixel buffer.
struct FrameRenderer {
    let geometry: OutputGeometry
    let orientation: CGImagePropertyOrientation
    private let context = CIContext(options: [.cacheIntermediates: false])
    private let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

    init(geometry: OutputGeometry, orientation: CGImagePropertyOrientation) {
        self.geometry = geometry
        self.orientation = orientation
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
        let hasAlpha = Self.hasAlpha(pixels)
        if hasAlpha {
            Self.unpremultiply(&pixels, width: width, height: height)
        }
        return RGBAFrame(width: width, height: height, pixels: pixels, hasAlpha: hasAlpha)
    }

    private static func hasAlpha(_ pixels: [UInt8]) -> Bool {
        stride(from: 3, to: pixels.count, by: 4).contains { pixels[$0] < 255 }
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
