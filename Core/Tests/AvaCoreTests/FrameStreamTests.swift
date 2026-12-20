@testable import AvaCore
import XCTest

final class FrameStreamTests: XCTestCase {
    func testStreamsResampledFramesAtTheOutputSize() async throws {
        let url = try await Fixtures.video(seconds: 2, fps: 30, width: 320, height: 240)
        defer { try? FileManager.default.removeItem(at: url) }

        var settings = ConversionSettings()
        settings.targetWidth = 160
        settings.fps = 10
        let stream = try await FrameStream.prepare(from: url, settings: settings)
        let frames = try await collect(stream)

        XCTAssertEqual(frames.count, 20)
        XCTAssertEqual(frames.first?.width, 160)
        XCTAssertEqual(frames.first?.height, 120)
        XCTAssertEqual(stream.width, 160)
        XCTAssertEqual(stream.height, 120)
    }

    func testOpaqueSourceHasNoAlpha() async throws {
        let url = try await Fixtures.video(seconds: 1, fps: 30, width: 64, height: 64)
        defer { try? FileManager.default.removeItem(at: url) }

        let stream = try await FrameStream.prepare(from: url, settings: ConversionSettings())

        XCTAssertFalse(stream.hasAlpha)
    }

    func testFramesFollowTheSourceTimeline() async throws {
        let url = try await Fixtures.video(seconds: 2, fps: 30, width: 64, height: 64)
        defer { try? FileManager.default.removeItem(at: url) }

        var settings = ConversionSettings()
        settings.fps = 5
        let reds = try await collect(FrameStream.prepare(from: url, settings: settings)).map { Int($0.pixels[0]) }

        XCTAssertEqual(reds, reds.sorted(), "red ramps up with the frame index, so resampled frames must ascend")
        XCTAssertLessThan(reds.first ?? 255, 20)
        XCTAssertGreaterThan(reds.last ?? 0, 200)
    }

    func testTrimLimitsTheStreamedRange() async throws {
        let url = try await Fixtures.video(seconds: 2, fps: 30, width: 64, height: 64)
        defer { try? FileManager.default.removeItem(at: url) }

        var settings = ConversionSettings()
        settings.fps = 10
        settings.trim = 0.5...1.0
        let frames = try await collect(FrameStream.prepare(from: url, settings: settings))

        XCTAssertEqual(frames.count, 5)
    }

    func testBounceDeliversTheInteriorBackwardsWhileHoldingOnlyOneChunk() async throws {
        let url = try await Fixtures.video(seconds: 2, fps: 30, width: 64, height: 64)
        defer { try? FileManager.default.removeItem(at: url) }

        var settings = ConversionSettings()
        settings.fps = 5
        settings.bounce = true
        var stream = try await FrameStream.prepare(from: url, settings: settings)
        stream.reverseChunkBytes = 3 * 64 * 64 * 4
        let reds = try await collect(stream).map { Int($0.pixels[0]) }

        let count = stream.timeline.sourceTimes.count
        XCTAssertEqual(reds.count, stream.timeline.entries.count)
        XCTAssertEqual(Array(reds[count...]), Array(reds[1..<(count - 1)].reversed()))
    }

    func testBounceChunksStartingBetweenSourceFramesMatchTheForwardPass() async throws {
        let url = try await Fixtures.video(seconds: 2, fps: 30, width: 64, height: 64)
        defer { try? FileManager.default.removeItem(at: url) }

        var settings = ConversionSettings()
        settings.fps = 24
        settings.bounce = true
        var stream = try await FrameStream.prepare(from: url, settings: settings)
        stream.reverseChunkBytes = 3 * 64 * 64 * 4
        let reds = try await collect(stream).map { Int($0.pixels[0]) }

        let count = stream.timeline.sourceTimes.count
        XCTAssertEqual(Array(reds[count...]), Array(reds[1..<(count - 1)].reversed()))
    }

    func testVideoInfoReadsDurationAndDisplaySize() async throws {
        let url = try await Fixtures.video(seconds: 1, fps: 30, width: 320, height: 240)
        defer { try? FileManager.default.removeItem(at: url) }

        let info = try await VideoInfo.load(from: url)

        XCTAssertEqual(info.duration, 1, accuracy: 0.05)
        XCTAssertEqual(info.size, CGSize(width: 320, height: 240))
    }

    private func collect(_ stream: FrameStream) async throws -> [RGBAFrame] {
        var frames: [RGBAFrame] = []
        try await stream.forEach { frame, _ in frames.append(frame) }
        return frames
    }
}
