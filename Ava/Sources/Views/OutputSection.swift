import AvaCore
import SwiftUI

/// Shared settings: size, pace, loop and crop. Applies to every format.
struct OutputSection: View {
    @EnvironmentObject private var state: AppState
    @FocusState private var focusedField: Field?

    private enum Field { case width, fps }

    private let speeds: [Double] = [0.5, 0.75, 1, 1.25, 1.5, 2, 3]
    private let loops: [(LoopCount, String)] = [(.forever, "Forever"), (.plays(1), "Once"), (.plays(2), "2 times"), (.plays(3), "3 times")]

    var body: some View {
        if state.exportRun != nil {
            exportingSummary
        } else {
            settings
        }
    }

    /// One line while exporting: the settings are read from the export's snapshot only through the preferences, which stay put.
    private var exportingSummary: some View {
        SectionCard(title: "Output", spacing: 0, verticalPadding: 12) {
            HStack(spacing: 8) {
                Text(exportingText)
                    .font(.system(size: 13))
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
                TablerIconView(.chevronDown, size: 14)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var exportingText: String {
        let width = state.outputGeometry.map { "\($0.outputWidth) px" } ?? "Original size"
        let fps = "\(state.preferences.fps.formatted(.number.precision(.fractionLength(0)))) fps"
        return [width, fps, paceSummary, state.cropAspect.title].joined(separator: " · ")
    }

    @ViewBuilder
    private var settings: some View {
        SectionCard(title: "Output", spacing: 0, verticalPadding: 4) {
            SettingRow(title: "Width", icon: .arrowsHorizontal) {
                HStack(spacing: 4) {
                    TextField("Original", value: $state.preferences.targetWidth, format: .number.grouping(.never))
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 64)
                        .focused($focusedField, equals: .width)
                        .onSubmit { focusedField = nil }
                        .onExitCommand { focusedField = nil }
                        .accessibilityLabel("Width in pixels, empty for the original width")
                    Text("px").foregroundStyle(.secondary)
                }
            }
            Divider()
            SettingRow(title: "Frame rate", icon: .stack) {
                HStack(spacing: 4) {
                    TextField("fps", value: fpsBinding, format: .number.precision(.fractionLength(0)))
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 48)
                        .focused($focusedField, equals: .fps)
                        .onSubmit { focusedField = nil }
                        .onExitCommand { focusedField = nil }
                        .accessibilityLabel("Frame rate in frames per second")
                    Text("fps").foregroundStyle(.secondary)
                    Stepper("Frame rate", value: fpsBinding, in: 1...50, step: 1)
                        .labelsHidden()
                }
            }
            Divider()
            SettingRow(title: "Speed · Loop", icon: .loop) {
                pace
            }
            Divider()
            SettingRow(title: "Crop", icon: .crop) {
                crop
            }
        }
        summary
    }

    /// Speed, loop count and bounce share one menu, so the card keeps four rows.
    private var pace: some View {
        Menu {
            Picker("Speed", selection: $state.preferences.speed) {
                ForEach(speeds, id: \.self) { Text("\($0.formatted())×").tag($0) }
            }
            Picker("Loop", selection: $state.preferences.loop) {
                ForEach(loops, id: \.0) { Text($0.1).tag($0.0) }
            }
            Toggle("Bounce, forward then backward", isOn: $state.preferences.bounce)
        } label: {
            Text(paceSummary)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .accessibilityLabel("Speed and loop")
        .accessibilityValue(paceSummary)
    }

    /// Typing 24 is one step instead of twelve clicks; whatever is typed stays between 1 and 50.
    private var fpsBinding: Binding<Double> {
        Binding(
            get: { state.preferences.fps },
            set: { state.preferences.fps = min(max($0.rounded(), 1), 50) }
        )
    }

    private var paceSummary: String {
        let loop = loops.first { $0.0 == state.preferences.loop }?.1 ?? ""
        let parts = ["\(state.preferences.speed.formatted())×", loop] + (state.preferences.bounce ? ["Bounce"] : [])
        return parts.joined(separator: " · ")
    }

    private var crop: some View {
        HStack(spacing: 6) {
            Text(state.cropAspect.title).foregroundStyle(.secondary)
            Button {
                state.isCropping.toggle()
            } label: {
                TablerIconView(.crop)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .foregroundStyle(state.isCropping ? Color.avaAccent : Color.secondary)
            .avaTooltip(state.isCropping ? "Finish cropping" : "Crop the video")
            .accessibilityLabel(state.isCropping ? "Finish cropping" : "Crop the video")
        }
    }

    private var summary: some View {
        HStack(spacing: 4) {
            if let geometry = state.outputGeometry {
                Text("\(geometry.outputWidth) × \(geometry.outputHeight) px · \(state.frameCount) frames")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .avaTooltip("Size and number of frames of the exported animation, after width, crop, trim, speed and frame rate.")
            }
            Spacer(minLength: 8)
            Menu("Presets") {
                ForEach(Preset.allCases) { preset in
                    Button(preset.summary) { state.apply(preset) }
                }
            }
            .menuStyle(.borderlessButton)
            .controlSize(.small)
            .fixedSize()
            .foregroundStyle(Color.avaAccentText)
            .avaTooltip("Sets frame rate, width, quality and AVIF chroma in one step. Speed, loop and crop stay as they are.")
        }
        .font(.system(size: 11))
        .padding(.top, -8)
    }
}
