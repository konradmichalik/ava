import AvaCore
@testable import Ava
import XCTest

final class ExportStatusTests: XCTestCase {
    private let run = ExportRun(frames: 510, formats: [.avif, .webp])

    func testDecodingPhaseReadsTheVideo() {
        XCTAssertEqual(ExportStatus.phase(progress: 0.05, run: run), "Reading the video")
    }

    func testEncodingPhaseStartsWhereTheConverterStopsDecoding() {
        XCTAssertEqual(ExportStatus.phase(progress: Converter.decodeShare, run: run), "Encoding AVIF and WebP")
    }

    func testEncodingPhaseListsThreeFormatsWithACommaAndAnAnd() {
        let all = ExportRun(frames: 10, formats: [.avif, .webp, .gif])
        XCTAssertEqual(ExportStatus.phase(progress: 0.5, run: all), "Encoding AVIF, WebP and GIF")
    }

    func testSingleFormatNeedsNoConjunction() {
        XCTAssertEqual(ExportStatus.phase(progress: 0.5, run: ExportRun(frames: 10, formats: [.gif])), "Encoding GIF")
    }

    func testRunKeepsTheFormatOrderOfTheRows() {
        XCTAssertEqual(ExportRun(frames: 1, formats: [.gif, .avif]).formats, [.avif, .gif])
    }

    func testFrameCountsDecodingAndEncodingEachFromZeroToAll() {
        XCTAssertEqual(ExportStatus.frame(progress: 0, run: run), 0)
        XCTAssertEqual(ExportStatus.frame(progress: Converter.decodeShare, run: run), 0)
        XCTAssertEqual(ExportStatus.frame(progress: Converter.decodeShare + 0.8 * 0.5, run: run), 255)
        XCTAssertEqual(ExportStatus.frame(progress: 1, run: run), 510)
    }

    func testFrameStaysWithinTheRun() {
        XCTAssertEqual(ExportStatus.frame(progress: 1.5, run: run), 510)
        XCTAssertEqual(ExportStatus.frame(progress: -1, run: run), 0)
    }

    func testNoEstimateBeforeThereIsSomethingToExtrapolate() {
        XCTAssertNil(ExportStatus.estimate(progress: 0.02, elapsed: 30))
        XCTAssertNil(ExportStatus.estimate(progress: 0.5, elapsed: 1))
    }

    func testEstimateExtrapolatesFromTheElapsedTime() throws {
        let seconds = try XCTUnwrap(ExportStatus.estimate(progress: 0.38, elapsed: 11))
        XCTAssertEqual(seconds, 17.9, accuracy: 0.1)
    }

    func testRemainingNamesSecondsMinutesAndTheEnd() {
        XCTAssertEqual(ExportStatus.remaining(seconds: 18), "About 18 s left")
        XCTAssertEqual(ExportStatus.remaining(seconds: 180), "About 3 min left")
        XCTAssertEqual(ExportStatus.remaining(seconds: 181), "About 4 min left")
        XCTAssertEqual(ExportStatus.remaining(seconds: 0.6), "Almost done")
    }

    func testFirstEstimateIsTakenAsIs() {
        XCTAssertEqual(ExportStatus.settle(shown: nil, estimate: 42), 42)
    }

    func testCountdownTicksDownInsteadOfFollowingEveryWobble() {
        XCTAssertEqual(ExportStatus.settle(shown: 20, estimate: 24), 19)
        XCTAssertEqual(ExportStatus.settle(shown: 20, estimate: 15), 19)
    }

    func testCountdownFollowsARealChangeOfPace() {
        XCTAssertEqual(ExportStatus.settle(shown: 20, estimate: 40), 40)
        XCTAssertEqual(ExportStatus.settle(shown: 60, estimate: 20), 20)
    }

    func testCountdownStopsAtZero() {
        XCTAssertEqual(ExportStatus.settle(shown: 0, estimate: 3), 0)
    }

    func testQuipsCycleAndNeverRunOut() {
        XCTAssertEqual(ExportStatus.quip(step: 0), ExportStatus.quips[0])
        XCTAssertEqual(ExportStatus.quip(step: ExportStatus.quips.count), ExportStatus.quips[0])
    }

    func testQuipsFollowTheVoice() {
        for quip in ExportStatus.quips {
            XCTAssertFalse(quip.contains("!"), quip)
            XCTAssertTrue(quip.hasSuffix("…"), quip)
            XCTAssertLessThanOrEqual(quip.count, 48, quip)
        }
    }
}
