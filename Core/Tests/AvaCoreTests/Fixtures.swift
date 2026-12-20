@testable import AvaCore
import AVFoundation
import CoreVideo
import Foundation

/// Test double for a decoded clip, so encoder tests need no video file.
struct InMemoryFrames: FrameSource {
    let frames: [RGBAFrame]
    let timeline: FrameTimeline
    let hasAlpha: Bool
    var width: Int { frames.first?.width ?? 0 }
    var height: Int { frames.first?.height ?? 0 }

    func forEach(_ body: (RGBAFrame, FrameTimeline.Entry) throws -> Void) async throws {
        for entry in timeline.entries {
            try body(frames[entry.sourceIndex], entry)
        }
    }
}

enum Fixtures {
    /// Frames with a moving gradient so consecutive frames differ.
    static func frames(count: Int, width: Int, height: Int, alpha: UInt8 = 255) -> InMemoryFrames {
        let images = (0..<count).map { (index: Int) -> RGBAFrame in
            let pixels = gradient(index: index, width: width, height: height, alpha: alpha)
            return RGBAFrame(width: width, height: height, pixels: pixels)
        }
        let timeline = FrameTimeline(start: 0, end: Double(count) / 10, fps: 10, speed: 1, bounce: false)
        return InMemoryFrames(frames: images, timeline: timeline, hasAlpha: alpha < 255)
    }

    /// Split out of `frames` with explicit types: Xcode 16's type checker gives up on the inline closure.
    private static func gradient(index: Int, width: Int, height: Int, alpha: UInt8) -> [UInt8] {
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let maxX = max(width - 1, 1)
        let maxY = max(height - 1, 1)
        let blue = UInt8((index * 60) % 256)
        for y in 0..<height {
            let green = UInt8(y * 255 / maxY)
            for x in 0..<width {
                let offset: Int = (y * width + x) * 4
                let red: Int = (x * 255 / maxX + index * 40) % 256
                pixels[offset] = UInt8(red)
                pixels[offset + 1] = green
                pixels[offset + 2] = blue
                pixels[offset + 3] = alpha
            }
        }
        return pixels
    }

    /// Writes a short H.264 test video of solid frames whose red channel encodes the frame index.
    static func video(seconds: Int, fps: Int32, width: Int, height: Int) async throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("ava-\(UUID().uuidString).mov")
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: width,
            kCVPixelBufferHeightKey as String: height,
        ])
        writer.add(input)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        let total = seconds * Int(fps)
        for index in 0..<total {
            while !input.isReadyForMoreMediaData {
                try await Task.sleep(nanoseconds: 1_000_000)
            }
            let buffer = try solidBuffer(pool: adaptor.pixelBufferPool, red: UInt8(index * 255 / max(total - 1, 1)))
            adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(index), timescale: fps))
        }
        input.markAsFinished()
        await writer.finishWriting()
        return url
    }

    private static func solidBuffer(pool: CVPixelBufferPool?, red: UInt8) throws -> CVPixelBuffer {
        var buffer: CVPixelBuffer?
        guard let pool, CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer) == kCVReturnSuccess, let buffer else {
            throw CocoaError(.featureUnsupported)
        }
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        let bytesPerRow = CVPixelBufferGetBytesPerRow(buffer)
        let height = CVPixelBufferGetHeight(buffer)
        guard let base = CVPixelBufferGetBaseAddress(buffer)?.assumingMemoryBound(to: UInt8.self) else {
            throw CocoaError(.featureUnsupported)
        }
        for row in 0..<height {
            for column in 0..<CVPixelBufferGetWidth(buffer) {
                let offset = row * bytesPerRow + column * 4
                base[offset] = 0
                base[offset + 1] = 0
                base[offset + 2] = red
                base[offset + 3] = 255
            }
        }
        return buffer
    }
}
