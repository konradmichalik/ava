import AvaCore
import SwiftUI

/// Bottom of the inspector: the one primary action, its progress, and what to do with the result.
struct ExportBar: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let progress = state.exportProgress {
                HStack {
                    ProgressView(value: progress)
                        .tint(Color.avaAccent)
                        .accessibilityLabel("Export progress")
                    Button("Cancel") { state.cancelExport() }
                        .keyboardShortcut(.cancelAction)
                }
            } else if let result = state.lastExport {
                ExportResultView(result: result)
                    .onAppear {
                        AccessibilityNotification.Announcement("Exported \(result.plan.formats.count) files").post()
                    }
            }
            HStack(spacing: 8) {
                if state.lastExport != nil {
                    Button {
                        state.revealExport()
                    } label: {
                        TablerLabel("Show in Finder", icon: .folder).frame(maxWidth: .infinity)
                    }
                }
                Button {
                    state.export()
                } label: {
                    TablerLabel(exportTitle, icon: .export).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.avaAccentStrong)
                .disabled(!state.canExport)
            }
            .controlSize(.large)
        }
        .padding(16)
    }

    private var exportTitle: String {
        if state.lastExport != nil {
            return "Export Again…"
        }
        switch state.enabledFormats.count {
        case 0: return "Select a Format"
        case 1: return "Export \(state.enabledFormats.keys.first?.displayName ?? "")…"
        default: return "Export \(state.enabledFormats.count) Files…"
        }
    }
}

private struct ExportResultView: View {
    @EnvironmentObject private var state: AppState
    let result: ExportResult

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                TablerIconView(.circleCheck)
                    .foregroundStyle(.green)
                Text(result.plan.formats.count == 1 ? "Exported 1 file" : "Exported \(result.plan.formats.count) files")
                    .font(.system(size: 13, weight: .medium))
                Spacer()
                Text(result.plan.directory.lastPathComponent)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            HStack(spacing: 8) {
                if let primary = result.plan.primary {
                    Button {
                        state.copyPrimaryFile()
                    } label: {
                        TablerLabel("Copy \(primary.displayName)", icon: .copy).frame(maxWidth: .infinity)
                    }
                    .help("Copies the \(primary.displayName) file")
                }
                if result.plan.formats.count > 1 {
                    Button {
                        state.copyPictureSnippet()
                    } label: {
                        TablerLabel("Copy <picture>", icon: .code).frame(maxWidth: .infinity)
                    }
                    .help("Copies a <picture> element with every exported format")
                }
            }
        }
    }
}
