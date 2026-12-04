import AvaCore
import Foundation

/// Where an export writes: one file per format, all sharing the name chosen in the save panel.
struct ExportPlan: Equatable {
    let directory: URL
    let baseName: String
    let formats: [OutputFormat]

    init(chosen url: URL, formats: some Collection<OutputFormat>) {
        let knownExtension = OutputFormat(rawValue: url.pathExtension.lowercased()) != nil
        directory = url.deletingLastPathComponent()
        baseName = knownExtension ? url.deletingPathExtension().lastPathComponent : url.lastPathComponent
        self.formats = OutputFormat.allCases.filter(formats.contains)
    }

    func url(for format: OutputFormat) -> URL {
        directory.appendingPathComponent("\(baseName).\(format.fileExtension)")
    }

    /// What Copy puts on the pasteboard: the first exported format in the order AVIF, WebP, GIF.
    var primary: OutputFormat? {
        formats.first
    }
}
