import AvaCore

/// A starting point for the Output and Formats settings. Speed, loop, bounce and which formats are on stay as they are.
enum Preset: CaseIterable, Identifiable {
    case screenRecording
    case smallFile
    case smoothMotion

    var id: Self { self }

    var title: String {
        switch self {
        case .screenRecording: "Screen recording"
        case .smallFile: "Small file"
        case .smoothMotion: "Smooth motion"
        }
    }

    var fps: Double {
        switch self {
        case .screenRecording: 12
        case .smallFile: 10
        case .smoothMotion: 24
        }
    }

    /// Upper limit; a smaller width the user chose, or a smaller source, is kept.
    var maxWidth: Int {
        switch self {
        case .screenRecording: 1200
        case .smallFile: 480
        case .smoothMotion: 1280
        }
    }

    /// nil keeps the quality as it is.
    func quality(for format: OutputFormat) -> Double? {
        switch (self, format) {
        case (.screenRecording, _): nil
        case (.smallFile, .avif): 45
        case (.smallFile, .webp): 60
        case (.smallFile, .gif): 70
        case (.smoothMotion, .avif): 70
        case (.smoothMotion, .webp): 80
        case (.smoothMotion, .gif): 90
        }
    }

    /// Colored UI text needs 4:4:4, everything else is smaller with 4:2:0.
    var chroma: ChromaSubsampling {
        self == .screenRecording ? .yuv444 : .yuv420
    }

    /// nil keeps the encoder effort as it is.
    var avifSpeed: Int? {
        self == .smallFile ? 4 : nil
    }

    var summary: String {
        "\(title) · \(Int(fps)) fps · up to \(maxWidth) px"
    }
}
