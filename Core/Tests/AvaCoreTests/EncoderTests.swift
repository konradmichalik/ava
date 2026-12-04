@testable import AvaCore
import ImageIO
import XCTest

final class EncoderTests: XCTestCase {
    func testAVIFIsAnImageSequence() throws {
        let data = try encode(.avif)

        XCTAssertEqual(String(bytes: data[4..<12], encoding: .ascii), "ftypavis")
    }

    func testAVIF444Encodes() throws {
        var settings = FormatSettings.defaults(for: .avif)
        settings.chroma = .yuv444

        XCTAssertGreaterThan(try encode(.avif, settings: settings).count, 0)
    }

    func testWebPIsAnimatedWithAllFrames() throws {
        let data = try encode(.webp)

        XCTAssertEqual(String(bytes: data[0..<4], encoding: .ascii), "RIFF")
        XCTAssertEqual(String(bytes: data[8..<12], encoding: .ascii), "WEBP")
        XCTAssertEqual(frameCount(data), 6)
    }

    func testGIFHasAllFrames() throws {
        let data = try encode(.gif)

        XCTAssertEqual(String(bytes: data[0..<6], encoding: .ascii), "GIF89a")
        XCTAssertEqual(frameCount(data), 6)
    }

    func testTransparentFramesKeepAlphaInWebP() throws {
        let frames = Fixtures.frames(count: 2, width: 32, height: 32, alpha: 0)
        let data = try Encoding.encode(frames: frames, format: .webp, settings: .defaults(for: .webp), loop: .forever, draft: true)
        let source = try XCTUnwrap(CGImageSourceCreateWithData(data as CFData, nil))
        let image = try XCTUnwrap(CGImageSourceCreateImageAtIndex(source, 0, nil))

        XCTAssertNotEqual(image.alphaInfo, .none)
        XCTAssertNotEqual(image.alphaInfo, .noneSkipLast)
    }

    func testLowerQualityGivesSmallerAVIF() throws {
        var low = FormatSettings.defaults(for: .avif)
        low.quality = 20
        var high = FormatSettings.defaults(for: .avif)
        high.quality = 90

        XCTAssertLessThan(try encode(.avif, settings: low).count, try encode(.avif, settings: high).count)
    }

    private func encode(_ format: OutputFormat, settings: FormatSettings? = nil) throws -> Data {
        try Encoding.encode(
            frames: Fixtures.frames(count: 6, width: 64, height: 48),
            format: format,
            settings: settings ?? .defaults(for: format),
            loop: .forever,
            draft: true
        )
    }

    private func frameCount(_ data: Data) -> Int {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return 0 }
        return CGImageSourceGetCount(source)
    }
}
