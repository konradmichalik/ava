import AppKit
import AvaCore
import Foundation

extension AppState {
    var canExport: Bool {
        phase == .ready && !enabledFormats.isEmpty && exportProgress == nil
    }

    /// Asks for a name, then writes one file per enabled format next to each other.
    func export() {
        guard canExport, let url = videoURL, let geometry = outputGeometry else { return }
        let formats = enabledFormats
        guard fitsInMemory(geometry) else { return }
        let panel = NSSavePanel()
        panel.title = "Export"
        panel.message = "Ava writes one file per selected format, side by side."
        panel.nameFieldStringValue = url.deletingPathExtension().lastPathComponent
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let chosen = panel.url else { return }

        let plan = ExportPlan(chosen: chosen, formats: formats.keys)
        guard confirmReplacing(plan) else { return }
        let settings = conversionSettings
        let exportedPreferences = preferences
        exportProgress = 0
        exportTask = Task {
            defer {
                exportProgress = nil
                DockBadge.clear()
            }
            do {
                let results = try await Converter.export(url: url, settings: settings, formats: formats) { value in
                    Task { @MainActor in self.reportProgress(value) }
                }
                try Task.checkCancellation()
                for (format, data) in results {
                    try data.write(to: plan.url(for: format), options: .atomic)
                }
                // Settings changed while encoding: the files are written, but their sizes are not the current answer.
                guard videoURL == url, preferences == exportedPreferences, conversionSettings == settings else { return }
                lastExport = ExportResult(
                    plan: plan, sizes: results.mapValues(\.count), width: geometry.outputWidth, height: geometry.outputHeight
                )
            } catch is CancellationError {
                return
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    /// Refuses before the save panel what the extractor would refuse after the user has named the files.
    private func fitsInMemory(_ geometry: OutputGeometry) -> Bool {
        let frames = FrameTimeline(range: trim, settings: conversionSettings).sourceTimes.count
        do {
            try FrameBudget.check(frames: frames, width: geometry.outputWidth, height: geometry.outputHeight)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// The save panel only checks the name without extension, so ask before replacing any of the format files.
    private func confirmReplacing(_ plan: ExportPlan) -> Bool {
        let existing = plan.formats.map(plan.url(for:)).filter { FileManager.default.fileExists(atPath: $0.path) }
        guard !existing.isEmpty else { return true }
        let alert = NSAlert()
        alert.messageText = existing.count == 1 ? "Replace the existing file?" : "Replace \(existing.count) existing files?"
        alert.informativeText = existing.map(\.lastPathComponent).joined(separator: ", ")
        alert.addButton(withTitle: "Replace")
        alert.addButton(withTitle: "Cancel")
        return alert.runModal() == .alertFirstButtonReturn
    }

    func cancelExport() {
        exportTask?.cancel()
    }

    private func reportProgress(_ value: Double) {
        guard exportProgress != nil else { return }
        exportProgress = value
        DockBadge.show(progress: value)
    }

    // MARK: - After export

    func copyPrimaryFile() {
        guard let result = lastExport, let format = result.plan.primary else { return }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.writeObjects([result.plan.url(for: format) as NSURL])
    }

    func copyPictureSnippet() {
        guard let snippet = lastExport?.snippet, !snippet.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(snippet, forType: .string)
    }

    func revealExport() {
        guard let result = lastExport else { return }
        NSWorkspace.shared.activateFileViewerSelecting(result.plan.formats.map(result.plan.url(for:)))
    }

    // MARK: - Format preview

    /// Encodes the estimate sample at final settings and shows it at 100 %.
    func showPreview(for format: OutputFormat) {
        guard let url = videoURL, let info, let formatSettings = preferences.formats[format], let geometry = outputGeometry else {
            return
        }
        let settings = conversionSettings
        loadingPreview = format
        Task {
            defer { loadingPreview = nil }
            do {
                let data = try await Converter.preview(
                    url: url, settings: settings, format: format, formatSettings: formatSettings, duration: info.duration
                )
                let file = FileManager.default.temporaryDirectory
                    .appendingPathComponent("ava-preview-\(UUID().uuidString).\(format.fileExtension)")
                try data.write(to: file)
                preview = FormatPreview(
                    format: format, fileURL: file, bytes: data.count, width: geometry.outputWidth, height: geometry.outputHeight
                )
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func closePreview() {
        if let preview {
            try? FileManager.default.removeItem(at: preview.fileURL)
            try? FileManager.default.removeItem(at: preview.pageURL)
        }
        preview = nil
    }
}

/// Export progress on the Dock icon, so a long AV1 encode is visible from other apps.
enum DockBadge {
    @MainActor
    static func show(progress: Double) {
        NSApp.dockTile.badgeLabel = "\(Int((progress * 100).rounded())) %"
    }

    @MainActor
    static func clear() {
        NSApp.dockTile.badgeLabel = nil
    }
}
