import SwiftUI

/// Flashes the new state (play or pause) in the middle of the stage and fades out, like a video player does.
struct PlaybackFlash: View {
    @ObservedObject var playback: Playback
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var opacity = 0.0
    @State private var scale = 1.0

    var body: some View {
        TablerIconView(playback.isPlaying ? .play : .pause, size: 28)
            .foregroundStyle(.white)
            .frame(width: 64, height: 64)
            .background(.black.opacity(0.55), in: Circle())
            .scaleEffect(scale)
            .opacity(opacity)
            .allowsHitTesting(false)
            .onChange(of: playback.toggles) { _, _ in
                Task { await flash() }
            }
    }

    private func flash() async {
        opacity = 1
        scale = 1
        try? await Task.sleep(for: .milliseconds(250))
        if reduceMotion {
            try? await Task.sleep(for: .milliseconds(300))
            opacity = 0
        } else {
            withAnimation(.easeOut(duration: 0.45)) {
                opacity = 0
                scale = 1.25
            }
        }
    }
}
