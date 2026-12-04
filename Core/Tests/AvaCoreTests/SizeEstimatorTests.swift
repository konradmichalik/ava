@testable import AvaCore
import XCTest

final class SizeEstimatorTests: XCTestCase {
    func testSampleIsCenteredInTheTrimmedRange() {
        let range = SizeEstimator.sampleRange(start: 10, end: 20)

        XCTAssertEqual(range.start, 14.25, accuracy: 0.0001)
        XCTAssertEqual(range.end, 15.75, accuracy: 0.0001)
    }

    func testShortRangesAreSampledWhole() {
        let range = SizeEstimator.sampleRange(start: 3, end: 4)

        XCTAssertEqual(range.start, 3)
        XCTAssertEqual(range.end, 4)
    }

    func testExtrapolationScalesByFrameCount() {
        XCTAssertEqual(SizeEstimator.extrapolate(sampleBytes: 30_000, sampleFrames: 15, totalFrames: 150), 300_000)
    }

    func testExtrapolationWithoutSampleFramesIsZero() {
        XCTAssertEqual(SizeEstimator.extrapolate(sampleBytes: 30_000, sampleFrames: 0, totalFrames: 150), 0)
    }
}
