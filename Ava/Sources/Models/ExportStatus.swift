import AvaCore
import Foundation

/// What an export is working on, fixed when it starts so toggling a format row mid-export does not change the text.
struct ExportRun: Equatable {
    let frames: Int
    let formats: [OutputFormat]

    init(frames: Int, formats: some Sequence<OutputFormat>) {
        self.frames = frames
        let chosen = Set(formats)
        self.formats = OutputFormat.allCases.filter(chosen.contains)
    }
}

/// The one line under the export progress: the real phase, then a made-up remark, then the phase again.
enum ExportStatus {
    static let quips = [
        "Teaching the pixels to loop",
        "Persuading AV1 to be brief",
        "Counting every pixel twice",
        "Asking the frames to hold still",
        "Squeezing out the last kilobyte",
        "Polishing the loop seam",
        "Negotiating with the encoder",
        "Sorting the frames by mood",
        "Folding the video a few more times",
    ]

    static func phase(progress: Double, run: ExportRun) -> String {
        guard progress >= Converter.decodeShare else {
            return "Reading \(run.frames) \(run.frames == 1 ? "frame" : "frames")"
        }
        let names = run.formats.map(\.displayName)
        guard let last = names.last, names.count > 1 else { return "Encoding \(names.first ?? "")" }
        return "Encoding \(names.dropLast().joined(separator: ", ")) and \(last)"
    }

    static func line(step: Int, phase: String) -> String {
        step.isMultiple(of: 2) ? phase : quips[(step / 2) % quips.count]
    }
}
