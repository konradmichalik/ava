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

    /// Seconds left by linear extrapolation. Nothing before 5 % and 2 s, when the number would jump around.
    static func estimate(progress: Double, elapsed: TimeInterval) -> Double? {
        guard progress >= 0.05, elapsed >= 2 else { return nil }
        return elapsed * (1 - progress) / progress
    }

    /// Counts down by one second per tick and only follows a new estimate when it differs clearly,
    /// because the raw estimate wobbles, most at the switch from decoding to encoding.
    static func settle(shown: Double?, estimate: Double) -> Double {
        guard let shown else { return estimate }
        let countdown = max(shown - 1, 0)
        let clearlySlower = estimate > countdown * 1.3 + 5
        let clearlyFaster = estimate < countdown * 0.7 - 5
        return clearlySlower || clearlyFaster ? estimate : countdown
    }

    static func remaining(seconds: Double) -> String {
        switch seconds {
        case ..<5: "Almost done"
        case ..<60: "About \(Int(seconds.rounded())) s left"
        default: "About \(Int((seconds / 60).rounded(.up))) min left"
        }
    }

    static func quip(step: Int) -> String {
        quips[step % quips.count]
    }
}
