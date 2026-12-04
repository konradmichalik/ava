@testable import AvaCore
import XCTest

final class PictureSnippetTests: XCTestCase {
    func testAllThreeFormatsUseGIFAsTheImgFallback() {
        let snippet = PictureSnippet.make(baseName: "demo", formats: [.gif, .avif, .webp], width: 800, height: 450)

        XCTAssertEqual(snippet, """
        <picture>
          <source srcset="demo.avif" type="image/avif">
          <source srcset="demo.webp" type="image/webp">
          <img src="demo.gif" width="800" height="450" alt="" loading="lazy">
        </picture>
        """)
    }

    func testWithoutGIFTheWebPBecomesTheFallback() {
        let snippet = PictureSnippet.make(baseName: "demo", formats: [.avif, .webp], width: 10, height: 20)

        XCTAssertEqual(snippet, """
        <picture>
          <source srcset="demo.avif" type="image/avif">
          <img src="demo.webp" width="10" height="20" alt="" loading="lazy">
        </picture>
        """)
    }

    func testFileNamesAreURLEncodedThenAttributeEscaped() {
        let snippet = PictureSnippet.make(baseName: "a\"b&c", formats: [.gif], width: 1, height: 1)

        XCTAssertTrue(snippet.contains("src=\"a%22b&amp;c.gif\""))
    }

    /// `srcset` splits on whitespace and commas, so a raw screen-recording name would break the source.
    func testSpacesAndCommasInSrcsetAreEncoded() {
        let snippet = PictureSnippet.make(baseName: "Screen Recording 1, 2", formats: [.avif, .gif], width: 1, height: 1)

        XCTAssertTrue(snippet.contains("srcset=\"Screen%20Recording%201%2C%202.avif\""))
    }

    func testNoFormatsGivesNoSnippet() {
        XCTAssertEqual(PictureSnippet.make(baseName: "demo", formats: [], width: 1, height: 1), "")
    }
}
