import CEncoders
import Foundation

/// libwebp's WebPAnimEncoder. Timestamps are absolute milliseconds; a final nil frame sets the last duration.
final class WebPAnimatedEncoder: AnimatedEncoder {
    private let encoder: OpaquePointer
    private var config = WebPConfig()
    private let width: Int
    private let height: Int
    private var endMs = 0

    init(width: Int, height: Int, settings: FormatSettings, loop: LoopCount, draft: Bool) throws {
        var options = WebPAnimEncoderOptions()
        guard WebPAnimEncoderOptionsInit(&options) != 0, WebPConfigInit(&config) != 0 else {
            throw EncodingError.encoderUnavailable(.webp)
        }
        options.anim_params.loop_count = loop.webpLoopCount
        guard let encoder = WebPAnimEncoderNew(Int32(width), Int32(height), &options) else {
            throw EncodingError.encoderUnavailable(.webp)
        }
        config.quality = Float(settings.quality)
        config.method = draft ? 0 : 4
        // Sharper chroma for UI captures with colored text, at a small cost in encode time.
        config.use_sharp_yuv = draft ? 0 : 1
        self.encoder = encoder
        self.width = width
        self.height = height
        guard WebPValidateConfig(&config) != 0 else { throw EncodingError.failed(.webp, "invalid configuration") }
    }

    deinit {
        WebPAnimEncoderDelete(encoder)
    }

    func add(_ frame: RGBAFrame, ptsMs: Int, durationMs: Int) throws {
        var picture = WebPPicture()
        guard WebPPictureInit(&picture) != 0 else { throw EncodingError.encoderUnavailable(.webp) }
        defer { WebPPictureFree(&picture) }
        picture.use_argb = 1
        picture.width = Int32(width)
        picture.height = Int32(height)
        let imported = frame.pixels.withUnsafeBufferPointer { buffer in
            WebPPictureImportRGBA(&picture, buffer.baseAddress, Int32(frame.width * 4))
        }
        guard imported != 0 else { throw EncodingError.failed(.webp, "frame import failed") }
        guard WebPAnimEncoderAdd(encoder, &picture, Int32(ptsMs), &config) != 0 else {
            throw EncodingError.failed(.webp, lastError)
        }
        endMs = ptsMs + durationMs
    }

    func finish() throws -> Data {
        guard WebPAnimEncoderAdd(encoder, nil, Int32(endMs), nil) != 0 else {
            throw EncodingError.failed(.webp, lastError)
        }
        var output = WebPData()
        WebPDataInit(&output)
        defer { WebPDataClear(&output) }
        guard WebPAnimEncoderAssemble(encoder, &output) != 0 else {
            throw EncodingError.failed(.webp, lastError)
        }
        return Data(bytes: output.bytes, count: output.size)
    }

    private var lastError: String {
        guard let message = WebPAnimEncoderGetError(encoder) else { return "unknown error" }
        return String(cString: message)
    }
}
