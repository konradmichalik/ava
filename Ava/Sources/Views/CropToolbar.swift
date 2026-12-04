import SwiftUI

/// Shown under the stage while cropping: aspect presets, the resulting size, Reset and Done.
struct CropToolbar: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        HStack(spacing: 8) {
            Picker("Crop aspect", selection: Binding(get: { state.cropAspect }, set: { state.setCropAspect($0) })) {
                ForEach(CropAspect.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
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
                .keyboardShortcut(.defaultAction)
        }
        .controlSize(.small)
    }
}
