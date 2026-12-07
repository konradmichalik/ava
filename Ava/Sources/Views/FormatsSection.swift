import AvaCore
import SwiftUI

/// One compact row per format: switch, icon, name, size, chevron, and a bar on a shared scale.
/// Rows start collapsed and open in place like an accordion; only one is open, so the list never scrolls.
struct FormatsSection: View {
    @EnvironmentObject private var state: AppState
    @State private var expanded: OutputFormat?

    var body: some View {
        SectionCard(title: "Formats") {
            ForEach(OutputFormat.allCases) { format in
                FormatRow(format: format, largestSize: largestSize, isExpanded: expandedBinding(format))
                if format != OutputFormat.allCases.last {
                    Divider()
                }
            }
        }
    }

    /// After an export the bars show the exact sizes, before it the estimates.
    private var largestSize: Int {
        state.enabledFormats.keys.compactMap { state.displayedSize(for: $0)?.bytes }.max() ?? 0
    }

    private func expandedBinding(_ format: OutputFormat) -> Binding<Bool> {
        Binding(get: { expanded == format }, set: { expanded = $0 ? format : nil })
    }
}

private struct FormatRow: View {
    @EnvironmentObject private var state: AppState
    let format: OutputFormat
    let largestSize: Int
    @Binding var isExpanded: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Toggle("Export \(format.displayName)", isOn: settings.enabled)
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .labelsHidden()
                TablerIconView(format.icon)
                    .foregroundStyle(isEnabled ? Color.avaAccent : Color.secondary)
                Button {
                    isExpanded.toggle()
                } label: {
                    HStack {
                        Text(format.displayName)
                            .font(.system(size: 13, weight: isExpanded ? .semibold : .medium))
                            .foregroundStyle(isEnabled ? .primary : .secondary)
                        Spacer()
                        sizeLabel
                        TablerIconView(isExpanded ? .chevronDown : .chevronRight, size: 14)
                            .foregroundStyle(.secondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .avaTooltip(state.displayedSize(for: format).map(sizeHelp) ?? "")
                .accessibilityValue(accessibilityState)
                .accessibilityHint(isExpanded ? "Hides the options" : "Shows quality and options")
                .disabled(!isEnabled)
            }
            if isEnabled {
                SizeBar(fraction: fraction)
                    .avaTooltip("Size against the original file. A full bar is as large as the original.")
            }
            if isEnabled, isExpanded {
                FormatOptions(format: format, settings: settings)
            }
        }
    }

    private var accessibilityState: String {
        let isUpdating = state.isEstimating && state.displayedSize(for: format)?.isExact == false
        let original = state.trimmedSourceBytes
        let size = state.displayedSize(for: format)
        let share = original > 0 ? size.map {
            ", \(Formatting.percent(Formatting.share($0.bytes, of: original))) of the original"
        } : nil
        let estimate = size?.isExact == false ? ", estimated" : ""
        return (isExpanded ? "Expanded" : "Collapsed") + estimate + (share ?? "") + (isUpdating ? ", updating" : "")
    }

    private var isEnabled: Bool {
        state.preferences.formats[format]?.enabled ?? false
    }

    /// Size against the original file, a full bar being as large as the original. Without a known original
    /// the bar compares the formats with each other.
    private var fraction: Double {
        guard let bytes = state.displayedSize(for: format)?.bytes else { return 0 }
        let reference = state.trimmedSourceBytes > 0 ? state.trimmedSourceBytes : largestSize
        guard reference > 0 else { return 0 }
        return min(Double(bytes) / Double(reference), 1)
    }

    @ViewBuilder
    private var sizeLabel: some View {
        if !isEnabled {
            Text("off").font(.system(size: 13)).foregroundStyle(.secondary)
        } else if let size = state.displayedSize(for: format) {
            let saving = saving(of: size)
            let isUpdating = state.isEstimating && !size.isExact
            HStack(spacing: 8) {
                if let saving {
                    Text("\u{2212}\(Formatting.percent(saving, digits: 0))")
                        .font(.system(size: 13, weight: .semibold).monospacedDigit())
                        .foregroundStyle(isUpdating ? Color.secondary : Color.avaAccentText)
                }
                Text(Formatting.bytes(size.bytes))
                    .font(.system(size: saving == nil ? 13 : 11).monospacedDigit())
                    .foregroundStyle(saving == nil && !isUpdating ? Color.primary : Color.secondary)
            }
        } else if state.isEstimating {
            ProgressView().controlSize(.mini)
        }
    }

    /// Share saved against the original, nil when the original is unknown or the file is not smaller.
    private func saving(of size: DisplayedSize) -> Double? {
        let original = state.trimmedSourceBytes
        guard original > 0 else { return nil }
        let saved = 1 - Formatting.share(size.bytes, of: original)
        return saved > 0 ? saved : nil
    }

    /// Size against the original file; the estimate also says where it comes from.
    private func sizeHelp(_ size: DisplayedSize) -> String {
        let source = size.isExact ? "Size of the exported file" : "Estimated from a short sample in the middle of the trimmed range"
        let original = state.trimmedSourceBytes
        guard original > 0 else { return source }
        return "\(Formatting.comparison(size.bytes, original: original))\n\(source)"
    }

    private var settings: Binding<FormatSettings> {
        state.settings(for: format)
    }
}

/// Quality for every format; chroma and encoder effort for AVIF only.
private struct FormatOptions: View {
    let format: OutputFormat
    @Binding var settings: FormatSettings
    @EnvironmentObject private var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            OptionRow(title: "Quality") {
                Slider(value: roundedQuality, in: 1...100) { Text("\(format.displayName) quality") }
                    .labelsHidden()
                Text("\(Int(settings.quality))")
                    .font(.system(size: 11).monospacedDigit())
                    .frame(width: 24, alignment: .trailing)
            }
            if format == .avif {
                OptionRow(title: "Chroma") {
                    AvaSegmented(title: "Chroma", selection: $settings.chroma, options: [(.yuv420, "4:2:0"), (.yuv444, "4:4:4")])
                    .avaTooltip("4:4:4 keeps colored text sharp and encodes with libaom, which is slower")
                    Spacer(minLength: 0)
                }
                OptionRow(title: "Encoder") {
                    AvaSegmented(title: "Encoder effort", selection: $settings.avifSpeed, options: [(8, "Fast"), (6, "Balanced"), (4, "Small")])
                    .avaTooltip("Small takes longer and saves a few percent")
                    Spacer(minLength: 0)
                }
            }
            previewButton
        }
        .padding(.top, 2)
    }

    /// Encodes the estimate sample at final quality, to judge artifacts before exporting.
    private var previewButton: some View {
        Button {
            state.showPreview(for: format)
        } label: {
            if state.loadingPreview == format {
                ProgressView().controlSize(.small)
            } else {
                TablerLabel("Preview", icon: .eye)
            }
        }
        .controlSize(.small)
        .buttonBorderShape(.capsule)
        .disabled(state.loadingPreview != nil)
        .accessibilityLabel("Preview \(format.displayName)")
        .accessibilityValue(state.loadingPreview == format ? "Loading" : "")
        .avaTooltip("Preview \(format.displayName) at final quality")
    }

    /// Whole numbers without `step:`, which would draw a hundred tick marks.
    private var roundedQuality: Binding<Double> {
        Binding(get: { settings.quality }, set: { settings.quality = $0.rounded() })
    }
}

private struct OptionRow<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .frame(width: 64, alignment: .leading)
            content
        }
    }
}

/// Size relative to the largest selected format.
private struct SizeBar: View {
    let fraction: Double

    var body: some View {
        GeometryReader { geometry in
            Capsule()
                .fill(.quaternary)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(Color.avaAccent)
                        .frame(width: max(geometry.size.width * fraction, fraction > 0 ? 4 : 0))
                }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
    }
}

private extension AppState {
    func settings(for format: OutputFormat) -> Binding<FormatSettings> {
        Binding(
            get: { self.preferences.formats[format] ?? .defaults(for: format) },
            set: { self.preferences.formats[format] = $0 }
        )
    }
}

private extension OutputFormat {
    var icon: TablerIcon {
        switch self {
        case .avif: .bolt
        case .webp: .photo
        case .gif: .movie
        }
    }
}
