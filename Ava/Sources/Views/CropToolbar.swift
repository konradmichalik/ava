import SwiftUI

/// Shown under the stage while cropping: aspect presets, the resulting size, Reset and Done.
struct CropToolbar: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        HStack(spacing: 8) {
            AvaSegmented(
                title: "Crop aspect",
                selection: Binding(get: { state.cropAspect }, set: { state.setCropAspect($0) }),
                options: CropAspect.allCases.map { ($0, $0.title) }
            )
            if let crop = state.outputGeometry?.cropPixels, let size = state.info?.size {
                Text("\(Int(crop.width)) × \(Int(crop.height)) px of \(Int(size.width)) × \(Int(size.height))")
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Button {
                state.resetCrop()
            } label: {
                TablerLabel("Reset", icon: .reset)
            }
            .disabled(state.crop == .fullFrame)
            Button("Done") { state.isCropping = false }
                .buttonStyle(TintButtonStyle())
                .keyboardShortcut(.defaultAction)
        }
        .controlSize(.small)
        .buttonBorderShape(.capsule)
    }
}

/// Tint capsule with accent text: confirms without competing with the filled Export button.
private struct TintButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Color.avaAccentText)
            .padding(.horizontal, 12)
            .frame(height: 28)
            .background(Color.avaTint, in: Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
