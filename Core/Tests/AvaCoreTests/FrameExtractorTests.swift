@testable import AvaCore
import XCTest

final class FrameExtractorTests: XCTestCase {
    func testExtractsResampledFramesAtTheOutputSize() async throws {
        let url = try await Fixtures.video(seconds: 2, fps: 30, width: 320, height: 240)
        defer { try? FileManager.default.removeItem(at: url) }

        var settings = ConversionSettings()
        settings.targetWidth = 160
        settings.fps = 10
        let sequence = try await FrameExtractor.extract(from: url, settings: settings)

        XCTAssertEqual(sequence.frames.count, 20)
        XCTAssertEqual(sequence.frames.first?.width, 160)
        XCTAssertEqual(sequence.frames.first?.height, 120)
        XCTAssertFalse(sequence.hasAlpha)
    }

    func testFramesFollowTheSourceTimeline() async throws {
        let url = try await Fixtures.video(seconds: 2, fps: 30, width: 64, height: 64)
        defer { try? FileManager.default.removeItem(at: url) }

        var settings = ConversionSettings()
        settings.fps = 5
        let sequence = try await FrameExtractor.extract(from: url, settings: settings)
        let reds = sequence.frames.map { Int($0.pixels[0]) }

        XCTAssertEqual(reds, reds.sorted(), "red ramps up with the frame index, so resampled frames must ascend")
        XCTAssertLessThan(reds.first ?? 255, 20)
        XCTAssertGreaterThan(reds.last ?? 0, 200)
    }

    func testTrimLimitsTheExtractedRange() async throws {
        let url = try await Fixtures.video(seconds: 2, fps: 30, width: 64, height: 64)
        defer { try? FileManager.default.removeItem(at: url) }

        var settings = ConversionSettings()
        settings.fps = 10
        settings.trim = 0.5...1.0
        let sequence = try await FrameExtractor.extract(from: url, settings: settings)

        XCTAssertEqual(sequence.frames.count, 5)
    }

    func testVideoInfoReadsDurationAndDisplaySize() async throws {
        let url = try await Fixtures.video(seconds: 1, fps: 30, width: 320, height: 240)
        defer { try? FileManager.default.removeItem(at: url) }

        let info = try await VideoInfo.load(from: url)

        XCTAssertEqual(info.duration, 1, accuracy: 0.05)
        XCTAssertEqual(info.size, CGSize(width: 320, height: 240))
    }
}
