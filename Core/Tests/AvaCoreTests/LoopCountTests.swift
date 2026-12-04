@testable import AvaCore
import XCTest

final class LoopCountTests: XCTestCase {
    func testForeverMapsToEachEncodersInfiniteValue() {
        XCTAssertEqual(LoopCount.forever.avifRepetitionCount, -1)
        XCTAssertEqual(LoopCount.forever.webpLoopCount, 0)
        XCTAssertEqual(LoopCount.forever.gifskiRepeat, 0)
    }

    func testPlayOnceDisablesLooping() {
        XCTAssertEqual(LoopCount.plays(1).avifRepetitionCount, 0)
        XCTAssertEqual(LoopCount.plays(1).webpLoopCount, 1)
        XCTAssertEqual(LoopCount.plays(1).gifskiRepeat, -1)
    }

    func testThreePlaysRepeatTwice() {
        XCTAssertEqual(LoopCount.plays(3).avifRepetitionCount, 2)
        XCTAssertEqual(LoopCount.plays(3).webpLoopCount, 3)
        XCTAssertEqual(LoopCount.plays(3).gifskiRepeat, 2)
    }

    func testLoopCountRoundTripsThroughCodable() throws {
        let data = try JSONEncoder().encode([LoopCount.forever, .plays(4)])

        XCTAssertEqual(try JSONDecoder().decode([LoopCount].self, from: data), [.forever, .plays(4)])
    }
}
