import AvaCore
import SwiftUI

/// One compact row per format: switch, name, size, preview, and a bar on a shared scale.
/// The selected row opens in place for its options; only one is open, so the list never scrolls.
struct FormatsSection: View {
    @EnvironmentObject private var state: AppState
    @State private var expanded: OutputFormat? = .avif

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
                Toggle("Export \(format.displayName)", isOn: setting(\.enabled))
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .labelsHidden()
                Button {
                    isExpanded.toggle()
                } label: {
                    HStack {
                        Text(format.displayName)
                            .font(.system(size: 13, weight: isExpanded ? .semibold : .medium))
                            .foregroundStyle(isEnabled ? .primary : .secondary)
                        Spacer()
                        sizeLabel
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(accessibilityState)
                .accessibilityHint(isExpanded ? "Hides the options" : "Shows quality and options")
                .disabled(!isEnabled)
                previewButton
            }
            if isEnabled {
                SizeBar(fraction: fraction)
            }
            if isEnabled, isExpanded {
                FormatOptions(format: format, setting: setting)
            }
        }
    }

    private var accessibilityState: String {
        let isUpdating = state.isEstimating && state.displayedSize(for: format)?.isExact == false
        return (isExpanded ? "Expanded" : "Collapsed") + (isUpdating ? ", updating" : "")
    }

    private var isEnabled: Bool {
        state.preferences.formats[format]?.enabled ?? false
    }

    private var fraction: Double {
        guard let bytes = state.displayedSize(for: format)?.bytes, largestSize > 0 else { return 0 }
        return Double(bytes) / Double(largestSize)
    }

    @ViewBuilder
    private var sizeLabel: some View {
        if !isEnabled {
            Text("off").font(.system(size: 13)).foregroundStyle(.secondary)
        } else if let size = state.displayedSize(for: format) {
            Text(size.isExact ? Formatting.bytes(size.bytes) : "≈ \(Formatting.bytes(size.bytes))")
                .font(.system(size: 13).monospacedDigit())
                .foregroundStyle(state.isEstimating && !size.isExact ? .secondary : .primary)
                .help(size.isExact ? "Size of the exported file" : "Estimated from a short sample in the middle of the trimmed range")
        } else if state.isEstimating {
            ProgressView().controlSize(.mini)
        }
    }

    private var previewButton: some View {
        Button {
            state.showPreview(for: format)
        } label: {
            if state.loadingPreview == format {
                ProgressView().controlSize(.mini).frame(width: 16, height: 16)
            } else {
                TablerIconView(.eye)
            }
        }
        .buttonStyle(.borderless)
        .foregroundStyle(isEnabled ? Color.avaAccent : Color.secondary.opacity(0.5))
        .disabled(!isEnabled || state.loadingPreview != nil)
        .help("Preview \(format.displayName) at final quality")
        .accessibilityLabel("Preview \(format.displayName)")
    }

    private func setting<Value>(_ keyPath: WritableKeyPath<FormatSettings, Value>) -> Binding<Value> {
        Binding(
            get: { (state.preferences.formats[format] ?? .defaults(for: format))[keyPath: keyPath] },
            set: { state.preferences.formats[format, default: .defaults(for: format)][keyPath: keyPath] = $0 }
        )
    }
}

/// Quality for every format; chroma and encoder effort for AVIF only.
private struct FormatOptions: View {
    let format: OutputFormat
    let setting: (WritableKeyPath<FormatSettings, Double>) -> Binding<Double>
    @EnvironmentObject private var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            OptionRow(title: "Quality") {
                Slider(value: roundedQuality, in: 1...100) { Text("\(format.displayName) quality") }
                    .labelsHidden()
                Text("\(Int(state.preferences.formats[format]?.quality ?? 0))")
                    .font(.system(size: 11).monospacedDigit())
                    .frame(width: 24, alignment: .trailing)
            }
            if format == .avif {
                OptionRow(title: "Chroma") {
                    Picker("Chroma", selection: avif(\.chroma)) {
                        Text("4:2:0").tag(ChromaSubsampling.yuv420)
                        Text("4:4:4").tag(ChromaSubsampling.yuv444)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                    .help("4:4:4 keeps colored text sharp and encodes with libaom, which is slower")
                    Spacer(minLength: 0)
                }
                OptionRow(title: "Encoder") {
                    Picker("Encoder effort", selection: avif(\.avifSpeed)) {
                        Text("Fast").tag(8)
                        Text("Balanced").tag(6)
                        Text("Small").tag(4)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                    .help("Small takes longer and saves a few percent")
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(.top, 2)
    }

    /// Whole numbers without `step:`, which would draw a hundred tick marks.
    private var roundedQuality: Binding<Double> {
        let quality = setting(\.quality)
        return Binding(get: { quality.wrappedValue }, set: { quality.wrappedValue = $0.rounded() })
    }

    private func avif<Value>(_ keyPath: WritableKeyPath<FormatSettings, Value>) -> Binding<Value> {
        Binding(
            get: { (state.preferences.formats[.avif] ?? .defaults(for: .avif))[keyPath: keyPath] },
            set: { state.preferences.formats[.avif, default: .defaults(for: .avif)][keyPath: keyPath] = $0 }
        )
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
                .frame(width: 56, alignment: .leading)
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
                        .frame(width: geometry.size.width * fraction)
                }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
    }
}
