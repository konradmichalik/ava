import AvaCore
import CoreGraphics
import Foundation

/// Everything that carries over to the next video. Trim and crop belong to one video and are not kept.
struct Preferences: Codable, Equatable {
    var targetWidth: Int? = 800
    var fps: Double = 15
    var speed: Double = 1
    var bounce = false
    var loop: LoopCount = .forever
    var formats: [OutputFormat: FormatSettings] = Dictionary(
        uniqueKeysWithValues: OutputFormat.allCases.map { ($0, FormatSettings.defaults(for: $0)) }
    )

    var conversionSettings: ConversionSettings {
        var settings = ConversionSettings()
        settings.targetWidth = targetWidth
        settings.fps = fps
        settings.speed = speed
        settings.bounce = bounce
        settings.loop = loop
        return settings
    }

    /// UI captures have sharp colored text: 4:2:0 smears it, high frame rates only add bytes.
    func applyingScreenRecordingPreset(sourceWidth: Int) -> Preferences {
        var preset = self
        preset.fps = 12
        preset.targetWidth = min(targetWidth ?? sourceWidth, sourceWidth, 1200)
        preset.formats[.avif]?.chroma = .yuv444
        return preset
    }
}

struct PreferencesStore {
    static let key = "preferences"
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> Preferences {
        guard let data = defaults.data(forKey: Self.key),
              let preferences = try? JSONDecoder().decode(Preferences.self, from: data) else {
            return Preferences()
        }
        return preferences
    }

    func save(_ preferences: Preferences) {
        guard let data = try? JSONEncoder().encode(preferences) else { return }
        defaults.set(data, forKey: Self.key)
    }
}
