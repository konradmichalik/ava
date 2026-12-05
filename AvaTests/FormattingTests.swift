@testable import Ava
import XCTest

final class FormattingTests: XCTestCase {
    func testShareIsTheFractionOfTheOriginal() {
        XCTAssertEqual(Formatting.share(412, of: 18_400), 0.0224, accuracy: 0.0001)
    }

    /// An unknown or empty original must not divide by zero or claim a saving.
    func testShareOfAnUnknownOriginalIsOne() {
        XCTAssertEqual(Formatting.share(412, of: 0), 1)
    }

    func testComparisonSaysSmallerForAShrinkingFormat() {
        XCTAssertTrue(Formatting.comparison(412, original: 18_400).hasSuffix("smaller"))
    }

    func testComparisonSaysLargerWhenTheFormatGrows() {
        XCTAssertTrue(Formatting.comparison(14_000, original: 5_000).hasSuffix("larger"))
    }

    func testFilesUsesTheSingular() {
        XCTAssertEqual(Formatting.files(1), "1 file")
        XCTAssertEqual(Formatting.files(3), "3 files")
    }

    func testTimeShowsTenths() {
        XCTAssertEqual(Formatting.time(65.34), "1:05.3")
    }
}
