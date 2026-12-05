@testable import Ava
import UniformTypeIdentifiers
import XCTest

final class VideoTypesTests: XCTestCase {
    func testEveryIdentifierIsAKnownMovieType() {
        XCTAssertEqual(VideoTypes.all.count, VideoTypes.identifiers.count)
        XCTAssertTrue(VideoTypes.all.allSatisfy { $0.conforms(to: .movie) })
    }

    func testAcceptsSupportedContainersOnly() {
        XCTAssertTrue(VideoTypes.accepts(URL(fileURLWithPath: "/tmp/clip.mov")))
        XCTAssertTrue(VideoTypes.accepts(URL(fileURLWithPath: "/tmp/clip.MP4")))
        XCTAssertFalse(VideoTypes.accepts(URL(fileURLWithPath: "/tmp/clip.webm")))
        XCTAssertFalse(VideoTypes.accepts(URL(fileURLWithPath: "/tmp/clip.mkv")))
    }

    func testInfoPlistDocumentTypesMatch() throws {
        let documentTypes = try XCTUnwrap(Bundle.main.object(forInfoDictionaryKey: "CFBundleDocumentTypes") as? [[String: Any]])
        XCTAssertEqual(documentTypes.first?["LSItemContentTypes"] as? [String], VideoTypes.identifiers)
    }

    func testInfoPlistServiceTypesMatch() throws {
        let services = try XCTUnwrap(Bundle.main.object(forInfoDictionaryKey: "NSServices") as? [[String: Any]])
        XCTAssertEqual(services.first?["NSSendFileTypes"] as? [String], VideoTypes.identifiers)
        XCTAssertEqual(services.first?["NSMessage"] as? String, "openVideo")
    }

    @MainActor
    func testAppDelegateAnswersTheServiceMessage() {
        XCTAssertTrue(AppDelegate().responds(to: Selector(("openVideo:userData:error:"))))
    }
}
