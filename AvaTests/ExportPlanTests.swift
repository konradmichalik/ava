@testable import Ava
import AvaCore
import XCTest

final class ExportPlanTests: XCTestCase {
    func testEveryFormatLandsNextToTheChosenName() {
        let plan = ExportPlan(chosen: URL(fileURLWithPath: "/tmp/out/demo.avif"), formats: [.gif, .avif])

        XCTAssertEqual(plan.baseName, "demo")
        XCTAssertEqual(plan.url(for: .gif).path, "/tmp/out/demo.gif")
        XCTAssertEqual(plan.url(for: .avif).path, "/tmp/out/demo.avif")
    }

    func testOnlyKnownExtensionsAreStripped() {
        let plan = ExportPlan(chosen: URL(fileURLWithPath: "/tmp/release.v2"), formats: [.webp])

        XCTAssertEqual(plan.baseName, "release.v2")
    }

    func testPrimaryIsTheFirstSelectedFormatInPreferenceOrder() {
        XCTAssertEqual(ExportPlan(chosen: URL(fileURLWithPath: "/a/b"), formats: [.gif, .webp]).primary, .webp)
        XCTAssertEqual(ExportPlan(chosen: URL(fileURLWithPath: "/a/b"), formats: [.gif, .avif, .webp]).primary, .avif)
    }
}
