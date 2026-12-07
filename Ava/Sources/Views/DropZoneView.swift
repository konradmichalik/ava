import SwiftUI

/// The empty window: the logo, tilted, over a dot grid that fades towards the middle.
struct DropZoneView: View {
    @EnvironmentObject private var state: AppState

    private let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)

    var body: some View {
        VStack(spacing: 12) {
            AvaLogo(size: 96, animatesOnAppear: true)
                .rotationEffect(.degrees(-6))
                .padding(.bottom, 4)
            Text("Drop a video")
                .font(.system(size: 20, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            Text("MP4, MOV or a screen recording. Ava shows the AVIF, WebP and GIF sizes before you export.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 360)
            Button {
                state.showOpenPanel()
            } label: {
                TablerLabel("Open Video…", icon: .folderOpen)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .tint(Color.avaAccentStrong)
            Text("or ⌘O")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            shape.fill(.background.secondary)
            DotGrid().clipShape(shape)
        }
        .overlay(shape.strokeBorder(Color.avaDropBorder, style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
        .padding(16)
    }
}
