import AvaCore
import SwiftUI

/// Shared settings: size, pace, loop and crop. Applies to every format.
struct OutputSection: View {
    @EnvironmentObject private var state: AppState

    private let speeds: [Double] = [0.5, 0.75, 1, 1.25, 1.5, 2, 3]

    var body: some View {
        SectionCard(title: "Output") {
            SettingRow(title: "Width") {
                HStack(spacing: 4) {
                    TextField("Original", value: $state.preferences.targetWidth, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 64)
                        .accessibilityLabel("Width in pixels, empty for the original width")
                    Text("px").foregroundStyle(.secondary)
                }
            }
            SettingRow(title: "Frame rate") {
                Stepper(value: $state.preferences.fps, in: 1...50, step: 1) {
                    Text("\(Int(state.preferences.fps)) fps").monospacedDigit()
                }
            }
            SettingRow(title: "Speed") {
                Picker("Speed", selection: $state.preferences.speed) {
                    ForEach(speeds, id: \.self) { Text("\($0.formatted())×").tag($0) }
                }
                .labelsHidden()
                .fixedSize()
            }
            SettingRow(title: "Loop") {
                Picker("Loop", selection: $state.preferences.loop) {
                    Text("Forever").tag(LoopCount.forever)
                    Text("Once").tag(LoopCount.plays(1))
                    Text("2 times").tag(LoopCount.plays(2))
                    Text("3 times").tag(LoopCount.plays(3))
                }
                .labelsHidden()
                .fixedSize()
            }
            SettingRow(title: "Bounce") {
                Toggle("Bounce, forward then backward", isOn: $state.preferences.bounce)
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .labelsHidden()
            }
            SettingRow(title: "Crop") {
                HStack(spacing: 6) {
                    Text(state.cropAspect.title).foregroundStyle(.secondary)
                    Button {
                        state.isCropping.toggle()
                    } label: {
                        TablerIconView(.crop)
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(state.isCropping ? Color.avaAccent : Color.secondary)
                    .help(state.isCropping ? "Finish cropping" : "Crop the video")
                    .accessibilityLabel(state.isCropping ? "Finish cropping" : "Crop the video")
                }
            }
        }
        summary
    }

    private var summary: some View {
        HStack(spacing: 4) {
            if let geometry = state.outputGeometry {
                Text("\(geometry.outputWidth) × \(geometry.outputHeight) px · \(state.frameCount) frames ·")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Button("Screen recording preset") { state.applyScreenRecordingPreset() }
                .buttonStyle(.plain)
                .foregroundStyle(Color.avaAccentText)
                .help("12 fps, at most 1200 px wide, AVIF with 4:4:4 chroma for sharp UI text")
        }
        .font(.system(size: 11))
        .padding(.top, -8)
    }
}
