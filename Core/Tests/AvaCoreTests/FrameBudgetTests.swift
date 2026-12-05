import XCTest
@testable import AvaCore

final class FrameBudgetTests: XCTestCase {
    func testDefaultSettingsFitForAMinute() throws {
        XCTAssertEqual(FrameBudget.bytes(frames: 900, width: 800, height: 450), 1_296_000_000)
        XCTAssertNoThrow(try FrameBudget.check(frames: 900, width: 800, height: 450))
    }

    func testFullHDHalfMinuteAt30FpsIsRefused() {
        XCTAssertThrowsError(try FrameBudget.check(frames: 900, width: 1920, height: 1080)) { error in
            XCTAssertEqual(error as? EncodingError, .tooLarge(neededBytes: 7_464_960_000))
        }
    }

    func testExactLimitPasses() {
        XCTAssertNoThrow(try FrameBudget.check(frames: 1, width: 32768, height: 16384))
    }

    func testMessageNamesTheRemedy() {
        let message = EncodingError.tooLarge(neededBytes: 3 << 30).errorDescription
        XCTAssertEqual(message, "The frames would need about 3 GB of memory. Shorten the trim or lower the width or frame rate.")
    }
}
