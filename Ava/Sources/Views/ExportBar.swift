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
                        AccessibilityNotification.Announcement("Exported \(Formatting.files(result.plan.formats.count))").post()
                    }
            }
            Button {
                state.export()
            } label: {
                TablerLabel(exportTitle, icon: .export).frame(maxWidth: .infinity)
            }
            .avaPrimaryButton()
            .controlSize(.large)
            .disabled(!state.canExport)
        }
        .buttonBorderShape(.capsule)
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
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                AvaLogo(size: 20, blinksContinuously: true)
                Text("Done! \(Formatting.files(result.plan.formats.count)) exported")
                    .font(.system(size: 13, weight: .medium))
                Spacer(minLength: 0)
            }
            HStack(spacing: 8) {
                copyMenu
                Button {
                    state.revealExport()
                } label: {
                    TablerLabel("Show in Finder", icon: .folder).avaSecondaryChrome()
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// One menu for every copy action, so the bar does not grow with the number of formats.
    private var copyMenu: some View {
        Menu {
            ForEach(result.plan.formats) { format in
                Button("Copy \(format.displayName) File") {
                    state.copyFile(format)
                    AccessibilityNotification.Announcement("Copied \(format.displayName) file").post()
                }
            }
            if result.plan.formats.count > 1 {
                Button("Copy <picture> Element") {
                    state.copyPictureSnippet()
                    AccessibilityNotification.Announcement("Copied picture element").post()
                }
            }
        } label: {
            HStack(spacing: 4) {
                TablerLabel("Copy", icon: .copy)
                TablerIconView(.chevronDown, size: 14)
            }
            .avaSecondaryChrome()
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .accessibilityLabel("Copy")
    }
}
