import AvaCore
import Foundation

/// What an export is working on, fixed when it starts so toggling a format row mid-export does not change the text.
struct ExportRun: Equatable {
    let frames: Int
    let formats: [OutputFormat]
    let started = Date()

    init(frames: Int, formats: some Sequence<OutputFormat>) {
        self.frames = frames
        let chosen = Set(formats)
        self.formats = OutputFormat.allCases.filter(chosen.contains)
    }
}

/// The texts of the export bar: the real phase, a frame counter, a time estimate and a made-up remark.
enum ExportStatus {
    static let quips = [
        "Folding the frames into a tiny envelope…",
        "Teaching the pixels to loop…",
        "Persuading AV1 to be brief…",
        "Counting every pixel twice…",
        "Asking the frames to hold still…",
        "Squeezing out the last kilobyte…",
        "Polishing the loop seam…",
        "Negotiating with the encoder…",
        "Sorting the frames by mood…",
    ]

    static func phase(progress: Double, run: ExportRun) -> String {
        guard progress >= Converter.decodeShare else { return "Reading the video" }
        let names = run.formats.map(\.displayName)
        guard let last = names.last, names.count > 1 else { return "Encoding \(names.first ?? "")" }
        return "Encoding \(names.dropLast().joined(separator: ", ")) and \(last)"
    }

    /// Frames done in the current phase, so the counter runs from 0 to all twice: decoding, then encoding.
    static func frame(progress: Double, run: ExportRun) -> Int {
        let share = progress < Converter.decodeShare
            ? progress / Converter.decodeShare
            : (progress - Converter.decodeShare) / (1 - Converter.decodeShare)
        return Int((min(max(share, 0), 1) * Double(run.frames)).rounded())
    }

    /// Linear extrapolation. Nothing before 5 % and 2 s, when the number would jump around.
    static func remaining(progress: Double, elapsed: TimeInterval) -> String? {
        guard progress >= 0.05, elapsed >= 2 else { return nil }
        let seconds = elapsed * (1 - progress) / progress
        switch seconds {
        case ..<5: return "Almost done"
        case ..<60: return "About \(Int(seconds.rounded())) s left"
        default: return "About \(Int((seconds / 60).rounded(.up))) min left"
        }
    }

    static func quip(step: Int) -> String {
        quips[step % quips.count]
    }
}
