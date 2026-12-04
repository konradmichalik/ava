@testable import Ava
import AvaCore
import XCTest

final class PreferencesTests: XCTestCase {
    // XCTest creates one instance per test method, so every test gets its own suite.
    private let defaults = UserDefaults(suiteName: "ava.tests.\(UUID().uuidString)") ?? .standard

    func testFirstLaunchUsesTheDefaults() {
        let preferences = PreferencesStore(defaults: defaults).load()

        XCTAssertEqual(preferences, Preferences())
        XCTAssertEqual(preferences.formats[.avif]?.enabled, true)
        XCTAssertEqual(preferences.formats[.gif]?.enabled, false)
    }

    func testSavedPreferencesComeBackForTheNextVideo() {
        let store = PreferencesStore(defaults: defaults)
        var preferences = Preferences()
        preferences.targetWidth = 640
        preferences.fps = 12
        preferences.loop = .plays(2)
        preferences.formats[.gif]?.enabled = true
        preferences.formats[.avif]?.quality = 42

        store.save(preferences)

        XCTAssertEqual(PreferencesStore(defaults: defaults).load(), preferences)
    }

    func testCorruptDataFallsBackToDefaults() {
        defaults.set(Data("not json".utf8), forKey: PreferencesStore.key)

        XCTAssertEqual(PreferencesStore(defaults: defaults).load(), Preferences())
    }

    func testPreferencesFillTheSharedSettingsButNotTrimOrCrop() {
        var preferences = Preferences()
        preferences.targetWidth = 500
        preferences.bounce = true

        let settings = preferences.conversionSettings

        XCTAssertEqual(settings.targetWidth, 500)
        XCTAssertTrue(settings.bounce)
        XCTAssertNil(settings.trim)
        XCTAssertEqual(settings.crop, CGRect(x: 0, y: 0, width: 1, height: 1))
    }

    func testScreenRecordingPresetSharpensTextAndCapsSize() {
        var preferences = Preferences()
        preferences.targetWidth = nil
        preferences.fps = 30

        let preset = preferences.applyingScreenRecordingPreset(sourceWidth: 2880)

        XCTAssertEqual(preset.formats[.avif]?.chroma, .yuv444)
        XCTAssertEqual(preset.fps, 12)
        XCTAssertEqual(preset.targetWidth, 1200)
        XCTAssertEqual(preferences.applyingScreenRecordingPreset(sourceWidth: 800).targetWidth, 800)
    }
}
