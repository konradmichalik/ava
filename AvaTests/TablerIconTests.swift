@testable import Ava
import AppKit
import XCTest

final class TablerIconTests: XCTestCase {
    /// A case added without running `scripts/fetch-tabler-icons.sh` would render as an empty frame.
    func testEveryIconResolvesToABundledTemplateAsset() {
        for icon in TablerIcon.allCases {
            let image = NSImage(named: icon.rawValue)
            XCTAssertNotNil(image, "Missing asset for TablerIcon.\(icon)")
            XCTAssertEqual(image?.isTemplate, true, "\(icon.rawValue) must be a template image so it can be tinted")
        }
    }

    /// Reads the checked-in folder, since an orphaned asset still loads fine from the bundle.
    func testEveryImagesetHasAnIconCase() throws {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Ava/Assets.xcassets/Icons")
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
            .filter { $0.hasSuffix(".imageset") }
            .map { String($0.dropLast(".imageset".count)) }
        let known = Set(TablerIcon.allCases.map(\.rawValue))

        for name in names {
            XCTAssertTrue(known.contains(name), "\(name).imageset has no TablerIcon case")
        }
    }
}
