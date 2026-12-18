import AvaCore
@testable import Ava
import XCTest

final class ExportStatusTests: XCTestCase {
    private let run = ExportRun(frames: 510, formats: [.avif, .webp])

    func testDecodingPhaseNamesTheFrameCount() {
        XCTAssertEqual(ExportStatus.phase(progress: 0.05, run: run), "Reading 510 frames")
    }

    func testSingleFrameIsSingular() {
        XCTAssertEqual(ExportStatus.phase(progress: 0, run: ExportRun(frames: 1, formats: [.gif])), "Reading 1 frame")
    }

    func testEncodingPhaseStartsWhereTheConverterStopsDecoding() {
        XCTAssertEqual(ExportStatus.phase(progress: Converter.decodeShare, run: run), "Encoding AVIF and WebP")
    }

    func testEncodingPhaseListsThreeFormatsWithACommaAndAnAnd() {
        let all = ExportRun(frames: 10, formats: [.avif, .webp, .gif])
        XCTAssertEqual(ExportStatus.phase(progress: 0.5, run: all), "Encoding AVIF, WebP and GIF")
    }

    func testRunKeepsTheFormatOrderOfTheRows() {
        XCTAssertEqual(ExportRun(frames: 1, formats: [.gif, .avif]).formats, [.avif, .gif])
    }

    func testLinesAlternateBetweenTheRealPhaseAndTheQuips() {
        XCTAssertEqual(ExportStatus.line(step: 0, phase: "Encoding AVIF"), "Encoding AVIF")
        XCTAssertEqual(ExportStatus.line(step: 1, phase: "Encoding AVIF"), ExportStatus.quips[0])
        XCTAssertEqual(ExportStatus.line(step: 2, phase: "Encoding AVIF"), "Encoding AVIF")
        XCTAssertEqual(ExportStatus.line(step: 3, phase: "Encoding AVIF"), ExportStatus.quips[1])
    }

    func testQuipsWrapAroundAndNeverRunOut() {
        let step = 2 * ExportStatus.quips.count + 1
        XCTAssertEqual(ExportStatus.line(step: step, phase: "x"), ExportStatus.quips[0])
    }

    func testQuipsFollowTheVoice() {
        for quip in ExportStatus.quips {
            XCTAssertFalse(quip.contains("!"), quip)
            XCTAssertLessThanOrEqual(quip.count, 40, quip)
        }
    }
}
