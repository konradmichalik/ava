@testable import AvaCore
import CoreGraphics
import XCTest

final class VideoInfoTests: XCTestCase {
    func testExactRotationsMapToOrientations() {
        XCTAssertEqual(VideoInfo.orientation(for: .identity), .up)
        XCTAssertEqual(VideoInfo.orientation(for: CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: 0, ty: 0)), .right)
        XCTAssertEqual(VideoInfo.orientation(for: CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: 0)), .left)
        XCTAssertEqual(VideoInfo.orientation(for: CGAffineTransform(a: -1, b: 0, c: 0, d: -1, tx: 0, ty: 0)), .down)
    }

    /// Phone recordings store cos(90°) as 6.1e-17 instead of 0.
    func testNearZeroComponentsStillCountAsRotated() {
        let transform = CGAffineTransform(a: 6.1e-17, b: 1, c: -1, d: 6.1e-17, tx: 1080, ty: 0)

        XCTAssertEqual(VideoInfo.orientation(for: transform), .right)
    }
}
