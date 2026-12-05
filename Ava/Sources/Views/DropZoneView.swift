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
        .padding(EdgeInsets(top: 4, leading: 16, bottom: 16, trailing: 16))
    }
}

/// Decorative dots every 24 pt, hidden in the middle so the text stays calm.
private struct DotGrid: View {
    var body: some View {
        Canvas { context, size in
            let spacing: CGFloat = 24
            for row in stride(from: spacing / 2, to: size.height, by: spacing) {
                for column in stride(from: spacing / 2, to: size.width, by: spacing) {
                    let dot = CGRect(x: column - 1.5, y: row - 1.5, width: 3, height: 3)
                    context.fill(Path(ellipseIn: dot), with: .color(.avaGridDot))
                }
            }
        }
        .mask(EllipticalGradient(stops: [.init(color: .clear, location: 0.22), .init(color: .black, location: 0.7)]))
        .accessibilityHidden(true)
    }
}
