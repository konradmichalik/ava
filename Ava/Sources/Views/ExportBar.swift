import AvaCore
import SwiftUI

/// Bottom of the inspector: the one primary action, its progress, and what to do with the result.
struct ExportBar: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let progress = state.exportProgress, let run = state.exportRun {
                ExportProgressView(progress: progress, run: run)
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
            if let run = state.exportRun, let progress = state.exportProgress {
                ExportRemaining(progress: progress, run: run)
            }
        }
        .buttonBorderShape(.capsule)
        .padding(16)
    }

    private var exportTitle: String {
        if state.exportProgress != nil {
            return "Exporting \(Formatting.files(state.enabledFormats.count))…"
        }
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

/// Phase and frame counter, a made-up remark that changes every few seconds, the bar with its percentage, and Cancel.
/// The inspector collapses Input and Output meanwhile, so this taller bar does not make it scroll.
private struct ExportProgressView: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let progress: Double
    let run: ExportRun

    private static let quipInterval = 3.5

    var body: some View {
        let phase = ExportStatus.phase(progress: progress, run: run)
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    HStack(spacing: 6) {
                        AvaSpinner()
                        Text(phase).font(.system(size: 13, weight: .semibold))
                    }
                    Text("Frame \(ExportStatus.frame(progress: progress, run: run)) of \(run.frames)")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                }
                .monospacedDigit()
                .lineLimit(1)
                quip
            }
            HStack(spacing: 12) {
                ProgressTrack(fraction: progress)
                Text("\(Int((progress * 100).rounded())) %")
                    .font(.system(size: 13, weight: .semibold))
                    .monospacedDigit()
                    .frame(minWidth: 34, alignment: .trailing)
                Button("Cancel") { state.cancelExport() }
                    .keyboardShortcut(.cancelAction)
            }
            .frame(height: 28)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Export progress")
        .accessibilityValue("\(phase), \(Int((progress * 100).rounded())) percent")
    }

    /// The made-up lines are a decoration, so they never reach VoiceOver and need no animation under Reduce Motion.
    private var quip: some View {
        TimelineView(.periodic(from: run.started, by: Self.quipInterval)) { context in
            let step = Int(context.date.timeIntervalSince(run.started) / Self.quipInterval)
            let line = ExportStatus.quip(step: step)
            Text(line)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .contentTransition(.opacity)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: line)
        }
        .frame(height: 16, alignment: .leading)
    }
}

/// The time estimate under the button. Its line stays reserved before the first estimate, so the bar keeps its height.
private struct ExportRemaining: View {
    let progress: Double
    let run: ExportRun
    @State private var seconds: Double?

    var body: some View {
        TimelineView(.periodic(from: run.started, by: 1)) { context in
            Text(seconds.map(ExportStatus.remaining(seconds:)) ?? " ")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .frame(height: 13, alignment: .leading)
                .onChange(of: context.date) { _, date in
                    guard let estimate = ExportStatus.estimate(progress: progress, elapsed: date.timeIntervalSince(run.started)) else { return }
                    seconds = ExportStatus.settle(shown: seconds, estimate: estimate)
                }
        }
        .accessibilityHidden(true)
    }
}

private struct ProgressTrack: View {
    let fraction: Double

    var body: some View {
        GeometryReader { geometry in
            Capsule()
                .fill(.quaternary)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(Color.avaAccent)
                        .frame(width: max(geometry.size.width * min(max(fraction, 0), 1), 8))
                }
        }
        .frame(height: 8)
    }
}

private struct ExportResultView: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var popped = false
    let result: ExportResult

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                AvaLogo(size: 40, blinksContinuously: true)
                    .scaleEffect(popped || reduceMotion ? 1 : 0.4)
                    .opacity(popped || reduceMotion ? 1 : 0)
                    .onAppear { withAnimation(.spring(duration: 0.4, bounce: 0.45)) { popped = true } }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Done!").font(.system(size: 17, weight: .semibold))
                    Text("\(Formatting.files(result.plan.formats.count)) exported")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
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
