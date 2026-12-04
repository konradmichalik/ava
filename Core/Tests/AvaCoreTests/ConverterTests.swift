@testable import AvaCore
import Synchronization
import XCTest

final class ConverterTests: XCTestCase {
    func testExportEncodesEverySelectedFormatAndReportsProgressToTheEnd() async throws {
        let url = try await Fixtures.video(seconds: 1, fps: 30, width: 128, height: 96)
        defer { try? FileManager.default.removeItem(at: url) }
        let reported = Mutex<[Double]>([])

        var settings = ConversionSettings()
        settings.fps = 10
        let formats: [OutputFormat: FormatSettings] = [.avif: .defaults(for: .avif), .gif: .defaults(for: .gif)]
        let results = try await Converter.export(url: url, settings: settings, formats: formats) { value in
            reported.withLock { $0.append(value) }
        }

        XCTAssertEqual(Set(results.keys), [.avif, .gif])
        let values = reported.withLock { $0 }
        XCTAssertEqual(values.last ?? 0, 1, accuracy: 0.0001)
        XCTAssertTrue(values.allSatisfy { (0...1).contains($0) })
    }

    func testEstimateReturnsASizePerFormat() async throws {
        let url = try await Fixtures.video(seconds: 3, fps: 30, width: 128, height: 96)
        defer { try? FileManager.default.removeItem(at: url) }

        let estimates = try await Converter.estimate(
            url: url, settings: ConversionSettings(), formats: [.webp: .defaults(for: .webp)], duration: 3
        )

        XCTAssertGreaterThan(estimates[.webp] ?? 0, 0)
    }

    func testProgressTrackerReportsTheSlowestFormat() {
        let reported = Mutex<[Double]>([])
        let tracker = ProgressTracker(formats: [.avif, .webp]) { value in reported.withLock { $0.append(value) } }

        tracker.update(.avif, 1)
        tracker.update(.webp, 0.5)

        XCTAssertEqual(reported.withLock { $0 }, [0, 0.5])
    }
}
