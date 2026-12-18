import AvaCore
import SwiftUI

/// Bottom of the inspector: the one primary action, its progress, and what to do with the result.
struct ExportBar: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if state.exportProgress == nil, let result = state.lastExport {
                ExportResultView(result: result)
                    .onAppear {
                        AccessibilityNotification.Announcement("Exported \(Formatting.files(result.plan.formats.count))").post()
                    }
            }
            actionSlot
        }
        .buttonBorderShape(.capsule)
        .padding(16)
    }

    /// The progress replaces the Export button in the same space, so the inspector above never changes height and starts to scroll.
    private var actionSlot: some View {
        let exporting = state.exportProgress != nil
        return ZStack {
            Button {
                state.export()
            } label: {
                TablerLabel(exportTitle, icon: .export).frame(maxWidth: .infinity)
            }
            .avaPrimaryButton()
            .controlSize(.large)
            .disabled(!state.canExport)
            .opacity(exporting ? 0 : 1)
            .accessibilityHidden(exporting)
            if let progress = state.exportProgress, let run = state.exportRun {
                ExportProgressRow(progress: progress, run: run)
            }
        }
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

private struct ExportProgressRow: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var started = Date()
    let progress: Double
    let run: ExportRun

    private static let interval = 3.5

    var body: some View {
        let phase = ExportStatus.phase(progress: progress, run: run)
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                TimelineView(.periodic(from: started, by: Self.interval)) { context in
                    let step = Int(context.date.timeIntervalSince(started) / Self.interval)
                    let line = ExportStatus.line(step: step, phase: phase)
                    Text(line)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .contentTransition(.opacity)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: line)
                        // The made-up lines stay out of VoiceOver, it only gets the real phase.
                        .accessibilityLabel(phase)
                }
                ProgressView(value: progress)
                    .tint(Color.avaAccent)
                    .accessibilityLabel("Export progress")
            }
            Button("Cancel") { state.cancelExport() }
                .keyboardShortcut(.cancelAction)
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
