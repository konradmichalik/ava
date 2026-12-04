@testable import Ava
import CoreGraphics
import XCTest

final class CropTests: XCTestCase {
    private let wide = CGSize(width: 1600, height: 900)

    func testFreeAspectCoversTheWholeFrame() {
        XCTAssertEqual(CropAspect.free.centeredRect(videoSize: wide), CGRect(x: 0, y: 0, width: 1, height: 1))
    }

    func testSquareInAWideVideoIsCenteredAndFullHeight() {
        let rect = CropAspect.square.centeredRect(videoSize: wide)

        XCTAssertEqual(rect.height, 1, accuracy: 0.0001)
        XCTAssertEqual(rect.width * wide.width, 900, accuracy: 0.01)
        XCTAssertEqual(rect.midX, 0.5, accuracy: 0.0001)
    }

    func testPortraitInAWideVideoIsFullHeight() {
        let rect = CropAspect.nineSixteen.centeredRect(videoSize: wide)

        XCTAssertEqual(rect.width * wide.width / (rect.height * wide.height), 9.0 / 16.0, accuracy: 0.0001)
    }

    func testMovingIsClampedInsideTheFrame() {
        let rect = CGRect(x: 0.5, y: 0.5, width: 0.4, height: 0.4)

        let moved = CropEditing.move(rect, by: CGSize(width: 0.5, height: -0.9))

        XCTAssertEqual(moved, CGRect(x: 0.6, y: 0, width: 0.4, height: 0.4))
    }

    func testResizingFreelyFollowsTheCorner() {
        let rect = CGRect(x: 0.1, y: 0.1, width: 0.2, height: 0.2)

        let resized = CropEditing.resize(rect, corner: CGPoint(x: 0.7, y: 0.5), aspect: .free, videoSize: wide)

        XCTAssertEqual(resized.width, 0.6, accuracy: 0.0001)
        XCTAssertEqual(resized.height, 0.4, accuracy: 0.0001)
    }

    func testResizingWithAnAspectKeepsItInPixels() {
        let rect = CGRect(x: 0, y: 0, width: 0.2, height: 0.2)

        let resized = CropEditing.resize(rect, corner: CGPoint(x: 0.5, y: 0.9), aspect: .square, videoSize: wide)

        XCTAssertEqual(resized.width * wide.width, resized.height * wide.height, accuracy: 0.01)
        XCTAssertLessThanOrEqual(resized.maxY, 1.0001)
    }

    func testResizingNeverCollapsesTheRect() {
        let rect = CGRect(x: 0.5, y: 0.5, width: 0.2, height: 0.2)

        let resized = CropEditing.resize(rect, corner: CGPoint(x: 0.1, y: 0.1), aspect: .free, videoSize: wide)

        XCTAssertGreaterThanOrEqual(resized.width, CropEditing.minimumSize)
        XCTAssertGreaterThanOrEqual(resized.height, CropEditing.minimumSize)
    }
}
