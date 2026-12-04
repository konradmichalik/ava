@testable import AvaCore
import CoreGraphics
import XCTest

final class OutputGeometryTests: XCTestCase {
    private let fullFrame = CGRect(x: 0, y: 0, width: 1, height: 1)

    func testWithoutTargetWidthTheCroppedSourceSizeIsKept() {
        let geometry = OutputGeometry(sourceSize: CGSize(width: 1920, height: 1080), crop: fullFrame, targetWidth: nil)

        XCTAssertEqual(geometry.outputWidth, 1920)
        XCTAssertEqual(geometry.outputHeight, 1080)
    }

    func testTargetWidthKeepsTheAspectRatioAndRoundsToEvenPixels() {
        let geometry = OutputGeometry(sourceSize: CGSize(width: 1920, height: 1080), crop: fullFrame, targetWidth: 801)

        XCTAssertEqual(geometry.outputWidth, 800)
        XCTAssertEqual(geometry.outputHeight, 450)
    }

    func testTargetWidthNeverUpscalesBeyondTheCrop() {
        let crop = CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.5)
        let geometry = OutputGeometry(sourceSize: CGSize(width: 1000, height: 600), crop: crop, targetWidth: 2000)

        XCTAssertEqual(geometry.outputWidth, 500)
        XCTAssertEqual(geometry.outputHeight, 300)
    }

    func testCropRectIsConvertedToBottomLeftPixelCoordinates() {
        let crop = CGRect(x: 0.1, y: 0.2, width: 0.5, height: 0.5)
        let geometry = OutputGeometry(sourceSize: CGSize(width: 1000, height: 500), crop: crop, targetWidth: nil)

        XCTAssertEqual(geometry.cropPixels, CGRect(x: 100, y: 150, width: 500, height: 250))
    }

    func testCropOutsideTheFrameIsClamped() {
        let crop = CGRect(x: 0.8, y: -0.2, width: 0.5, height: 0.5)
        let geometry = OutputGeometry(sourceSize: CGSize(width: 100, height: 100), crop: crop, targetWidth: nil)

        XCTAssertEqual(geometry.cropPixels, CGRect(x: 80, y: 70, width: 20, height: 30))
    }

    func testTinyOutputIsAtLeastTwoByTwo() {
        let geometry = OutputGeometry(sourceSize: CGSize(width: 1000, height: 10), crop: fullFrame, targetWidth: 10)

        XCTAssertEqual(geometry.outputWidth, 10)
        XCTAssertEqual(geometry.outputHeight, 2)
    }
}
