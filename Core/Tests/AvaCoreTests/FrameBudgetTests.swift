import XCTest
@testable import AvaCore

final class FrameBudgetTests: XCTestCase {
    func testDefaultSettingsFitForAMinute() throws {
        XCTAssertEqual(FrameBudget.bytes(frames: 900, width: 800, height: 450), 1_296_000_000)
        XCTAssertNoThrow(try FrameBudget.check(frames: 900, width: 800, height: 450))
    }

    func testFullHDHalfMinuteAt30FpsIsRefused() {
        XCTAssertThrowsError(try FrameBudget.check(frames: 900, width: 1920, height: 1080, limit: 2 << 30)) { error in
            XCTAssertEqual(error as? EncodingError, .tooLarge(neededBytes: 7_464_960_000, limitBytes: 2 << 30))
        }
    }

    func testExactLimitPasses() {
        XCTAssertNoThrow(try FrameBudget.check(frames: 1, width: 32768, height: 16384, limit: 2 << 30))
        XCTAssertThrowsError(try FrameBudget.check(frames: 2, width: 32768, height: 16384, limit: 2 << 30))
    }

    func testLimitIsTwoFifthsOfMemoryButAtLeastTwoGiB() {
        XCTAssertEqual(FrameBudget.limit(physicalMemory: 24 << 30), 24 * (2 << 30) / 5)
        XCTAssertEqual(FrameBudget.limit(physicalMemory: 4 << 30), 2 << 30)
    }

    func testWideClipThatFailedUnderTheFixedLimitFitsOn24GB() {
        XCTAssertNoThrow(try FrameBudget.check(frames: 510, width: 1280, height: 924, limit: FrameBudget.limit(physicalMemory: 24 << 30)))
    }

    func testMessageNamesTheRemedy() {
        let message = EncodingError.tooLarge(neededBytes: 3 << 30, limitBytes: 2 << 30).errorDescription
        XCTAssertEqual(
            message,
            "The frames would need about 3 GB of memory, this Mac allows 2 GB. Shorten the trim or lower the width or frame rate."
        )
    }
}
