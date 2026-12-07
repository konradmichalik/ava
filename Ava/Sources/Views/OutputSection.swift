import AvaCore
import SwiftUI

/// Shared settings: size, pace, loop and crop. Applies to every format.
struct OutputSection: View {
    @EnvironmentObject private var state: AppState
    @FocusState private var widthFocused: Bool

    private let speeds: [Double] = [0.5, 0.75, 1, 1.25, 1.5, 2, 3]
    private let loops: [(LoopCount, String)] = [(.forever, "Forever"), (.plays(1), "Once"), (.plays(2), "2 times"), (.plays(3), "3 times")]

    var body: some View {
        SectionCard(title: "Output", spacing: 0, verticalPadding: 4) {
            SettingRow(title: "Width", icon: .arrowsHorizontal) {
                HStack(spacing: 4) {
                    TextField("Original", value: $state.preferences.targetWidth, format: .number.grouping(.never))
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 64)
                        .focused($widthFocused)
                        .onSubmit { widthFocused = false }
                        .onExitCommand { widthFocused = false }
                        .accessibilityLabel("Width in pixels, empty for the original width")
                    Text("px").foregroundStyle(.secondary)
                }
            }
            Divider()
            SettingRow(title: "Frame rate", icon: .stack) {
                Stepper(value: $state.preferences.fps, in: 1...50, step: 1) {
                    Text("\(Int(state.preferences.fps)) fps").monospacedDigit()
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
