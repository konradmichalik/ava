import CEncoders
import Foundation

/// libavif with SVT-AV1 for 4:2:0 and libaom for 4:4:4, which SVT-AV1 rejects ("Only support 420 now").
/// Timescale is 1000, so durations are passed in milliseconds.
final class AVIFAnimatedEncoder: AnimatedEncoder {
    private let encoder: UnsafeMutablePointer<avifEncoder>
    private let settings: FormatSettings
    private let hasAlpha: Bool
    private let width: Int
    private let height: Int

    /// SVT-AV1 prints its configuration banner to stderr per encoder unless told otherwise. Errors stay visible.
    private static let quietSVT: Void = {
        setenv("SVT_LOG", "1", 0)
    }()

    init(width: Int, height: Int, settings: FormatSettings, loop: LoopCount, hasAlpha: Bool, draft: Bool) throws {
        Self.quietSVT
        guard let encoder = avifEncoderCreate() else { throw EncodingError.encoderUnavailable(.avif) }
        let quality = Int32(settings.quality.rounded())
        encoder.pointee.codecChoice = settings.chroma == .yuv444 ? AVIF_CODEC_CHOICE_AOM : AVIF_CODEC_CHOICE_SVT
        encoder.pointee.maxThreads = Int32(ProcessInfo.processInfo.activeProcessorCount)
        encoder.pointee.speed = draft ? 10 : Int32(settings.avifSpeed)
        encoder.pointee.quality = quality
        encoder.pointee.qualityAlpha = min(quality + 20, 100)
        encoder.pointee.timescale = 1000
        encoder.pointee.repetitionCount = loop.avifRepetitionCount
        self.encoder = encoder
        self.settings = settings
        self.hasAlpha = hasAlpha
        self.width = width
        self.height = height
    }

    deinit {
        avifEncoderDestroy(encoder)
    }

    func add(_ frame: RGBAFrame, ptsMs: Int, durationMs: Int) throws {
        let format = settings.chroma == .yuv444 ? AVIF_PIXEL_FORMAT_YUV444 : AVIF_PIXEL_FORMAT_YUV420
        guard let image = avifImageCreate(UInt32(width), UInt32(height), UInt32(settings.bitDepth), format) else {
            throw EncodingError.encoderUnavailable(.avif)
        }
        defer { avifImageDestroy(image) }
        image.pointee.yuvRange = AVIF_RANGE_FULL
        image.pointee.colorPrimaries = avifColorPrimaries(AVIF_COLOR_PRIMARIES_BT709)
        image.pointee.transferCharacteristics = avifTransferCharacteristics(AVIF_TRANSFER_CHARACTERISTICS_SRGB)
        image.pointee.matrixCoefficients = avifMatrixCoefficients(AVIF_MATRIX_COEFFICIENTS_BT601)

        var rgb = avifRGBImage()
        avifRGBImageSetDefaults(&rgb, image)
        rgb.format = AVIF_RGB_FORMAT_RGBA
        rgb.depth = 8
        rgb.ignoreAlpha = hasAlpha ? AVIF_FALSE : AVIF_TRUE
        rgb.rowBytes = UInt32(frame.width * 4)

        let converted = frame.pixels.withUnsafeBufferPointer { buffer in
            rgb.pixels = UnsafeMutablePointer(mutating: buffer.baseAddress)
            return avifImageRGBToYUV(image, &rgb)
        }
        try check(converted)
        try check(avifEncoderAddImage(encoder, image, UInt64(max(durationMs, 1)), avifAddImageFlags(AVIF_ADD_IMAGE_FLAG_NONE.rawValue)))
    }

    func finish() throws -> Data {
        var output = avifRWData()
        defer { avifRWDataFree(&output) }
        try check(avifEncoderFinish(encoder, &output))
        return Data(bytes: output.data, count: output.size)
    }

    private func check(_ result: avifResult) throws {
        guard result != AVIF_RESULT_OK else { return }
        throw EncodingError.failed(.avif, String(cString: avifResultToString(result)))
    }
}
