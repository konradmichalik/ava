@testable import AvaCore
import XCTest

final class FrameTimelineTests: XCTestCase {
    func testOneSecondAtTenFpsGivesTenFramesOfHundredMilliseconds() {
        let timeline = FrameTimeline(start: 2, end: 3, fps: 10, speed: 1, bounce: false)

        XCTAssertEqual(timeline.sourceTimes.count, 10)
        XCTAssertEqual(timeline.sourceTimes.first ?? -1, 2, accuracy: 0.0001)
        XCTAssertEqual(timeline.sourceTimes.last ?? -1, 2.9, accuracy: 0.0001)
        XCTAssertEqual(timeline.entries.map(\.ptsMs), [0, 100, 200, 300, 400, 500, 600, 700, 800, 900])
        XCTAssertTrue(timeline.entries.allSatisfy { $0.durationMs == 100 })
        XCTAssertEqual(timeline.entries.reduce(0) { $0 + $1.durationMs }, 1000)
    }

    func testDoubleSpeedHalvesTheFrameCountAndSkipsSourceTime() {
        let timeline = FrameTimeline(start: 0, end: 2, fps: 10, speed: 2, bounce: false)

        XCTAssertEqual(timeline.sourceTimes.count, 10)
        XCTAssertEqual(timeline.sourceTimes[1], 0.2, accuracy: 0.0001)
        XCTAssertEqual(timeline.entries.reduce(0) { $0 + $1.durationMs }, 1000)
    }

    func testBounceAppendsReversedFramesWithoutRepeatingTheEnds() {
        let timeline = FrameTimeline(start: 0, end: 0.4, fps: 10, speed: 1, bounce: true)

        XCTAssertEqual(timeline.sourceTimes.count, 4)
        XCTAssertEqual(timeline.entries.map(\.sourceIndex), [0, 1, 2, 3, 2, 1])
        XCTAssertEqual(timeline.entries.map(\.ptsMs), [0, 100, 200, 300, 400, 500])
    }

    func testDurationsSumExactlyWhenTheFrameRateDoesNotDivideIntoMilliseconds() {
        let timeline = FrameTimeline(start: 0, end: 1, fps: 30, speed: 1, bounce: false)

        XCTAssertEqual(timeline.entries.count, 30)
        XCTAssertEqual(timeline.entries.reduce(0) { $0 + $1.durationMs }, 1000)
        XCTAssertEqual(Set(timeline.entries.map(\.durationMs)), [33, 34])
    }

    func testAVeryShortRangeStillYieldsOneFrame() {
        let timeline = FrameTimeline(start: 1, end: 1.01, fps: 10, speed: 1, bounce: true)

        XCTAssertEqual(timeline.entries.count, 1)
        XCTAssertEqual(timeline.entries.first?.durationMs, 100)
    }

    func testTrimIsClampedToTheVideo() {
        var settings = ConversionSettings()
        XCTAssertEqual(settings.range(duration: 8), 0...8)

        settings.trim = 2...Double.greatestFiniteMagnitude
        XCTAssertEqual(settings.range(duration: 8), 2...8)

        settings.trim = 12...20
        XCTAssertEqual(settings.range(duration: 8), 8...8)
    }
}
