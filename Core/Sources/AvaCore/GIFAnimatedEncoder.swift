import CEncoders
import Foundation

/// The gifski library. It quantizes on its own threads and hands finished bytes to the write callback.
final class GIFAnimatedEncoder: AnimatedEncoder {
    private let handle: OpaquePointer
    private let sink = Sink()
    private var frameNumber: UInt32 = 0
    private var finished = false

    init(width: Int, height: Int, settings: FormatSettings, loop: LoopCount, draft: Bool) throws {
        var options = GifskiSettings(
            width: 0,
            height: 0,
            quality: UInt8(min(max(settings.quality.rounded(), 1), 100)),
            fast: draft,
            repeat: loop.gifskiRepeat
        )
        guard let handle = gifski_new(&options) else { throw EncodingError.encoderUnavailable(.gif) }
        self.handle = handle
        let context = Unmanaged.passUnretained(sink).toOpaque()
        gifski_set_error_message_callback(handle, { _, _ in }, nil)
        let status = gifski_set_write_callback(handle, { length, buffer, context in
            guard let buffer, let context else { return Int32(GIFSKI_NULL_ARG.rawValue) }
            Unmanaged<Sink>.fromOpaque(context).takeUnretainedValue().append(buffer, length)
            return Int32(GIFSKI_OK.rawValue)
        }, context)
        // deinit runs after a throw from a fully initialised class and frees the handle there.
        guard status == GIFSKI_OK else { throw EncodingError.encoderUnavailable(.gif) }
    }

    deinit {
        // gifski_finish also frees the handle and joins its threads.
        if !finished {
            _ = gifski_finish(handle)
        }
    }

    func add(_ frame: RGBAFrame, ptsMs: Int, durationMs: Int) throws {
        let status = frame.pixels.withUnsafeBufferPointer { buffer in
            gifski_add_frame_rgba(
                handle, frameNumber, UInt32(frame.width), UInt32(frame.height), buffer.baseAddress, Double(ptsMs) / 1000
            )
        }
        guard status == GIFSKI_OK else { throw EncodingError.failed(.gif, "frame \(frameNumber) rejected (\(status.rawValue))") }
        frameNumber += 1
    }

    func finish() throws -> Data {
        finished = true
        let status = gifski_finish(handle)
        guard status == GIFSKI_OK else { throw EncodingError.failed(.gif, "finish failed (\(status.rawValue))") }
        return sink.data
    }
}

/// Collects bytes from gifski's writer thread.
private final class Sink: @unchecked Sendable {
    private let lock = NSLock()
    private var buffer = Data()

    func append(_ bytes: UnsafePointer<UInt8>, _ count: Int) {
        guard count > 0 else { return }
        lock.withLock { buffer.append(bytes, count: count) }
    }

    var data: Data {
        lock.withLock { buffer }
    }
}
