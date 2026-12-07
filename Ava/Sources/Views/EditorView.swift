import AvaCore
import SwiftUI

/// Stage left (video, playback, trim or crop), inspector right.
struct EditorView: View {
    @EnvironmentObject private var state: AppState
    @StateObject private var playback = Playback()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            // The title bar stays one colour across the window, closed by a line under it.
            Divider()
            HStack(spacing: 0) {
                stage
                    .padding(16)
                Divider()
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            InputSection()
                            OutputSection()
                            FormatsSection()
                        }
                        .padding(16)
                    }
                    Divider()
                    ExportBar()
                }
                .frame(width: 340)
                .background(.background.secondary, ignoresSafeAreaEdges: [])
            }
        }
    }

    @ViewBuilder
    private var stage: some View {
        if let url = state.videoURL, let info = state.info {
            VStack(spacing: 12) {
                ZStack {
                    stageBackdrop
                    video(size: info.size)
                }
                if state.isCropping {
                    CropToolbar()
                        .frame(height: 50)
                } else {
                    HStack(alignment: .top, spacing: 12) {
                        PlayButton(isPlaying: playback.isPlaying) { playback.toggle() }
                        TrimBar(
                            range: $state.trim, duration: info.duration, playhead: playback.time,
                            onScrub: { playback.scrub(url: url, duration: info.duration, to: $0) },
                            onScrubEnd: { playback.endScrub(url: url, range: state.trim) },
                            onSeek: { playback.seek(to: $0) }
                        )
                    }
                    .frame(height: 50)
                }
            }
            .onChange(of: PlaybackSource(url: url, range: state.trim), initial: true) { _, source in
                playback.load(url: source.url, range: source.range, autoplay: !reduceMotion)
            }
            .onChange(of: state.preferences.speed, initial: true) { _, speed in playback.setSpeed(speed) }
        }
    }
}

extension EditorView {
    /// The dot grid of the empty window, so the space around a video that does not fill the stage is not a black frame.
    private var stageBackdrop: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(.background.secondary)
            .overlay { DotGrid().clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)) }
    }

    /// The video at its own aspect ratio, so its rounded corners sit on the picture itself.
    private func video(size: CGSize) -> some View {
        ZStack {
            LoopingPlayerView(player: playback.player)
            PlaybackFlash(playback: playback)
            CropOverlay(crop: $state.crop, videoSize: size, aspect: state.cropAspect, isEditing: state.isCropping)
            if !state.isCropping {
                // Mouse shortcut on top of the AppKit player; the play button stays the accessible control.
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { playback.toggle() }
                    .help(playback.isPlaying ? "Click to pause" : "Click to play")
                    .accessibilityHidden(true)
            }
        }
        .aspectRatio(size, contentMode: .fit)
        .background(.black)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct PlaybackSource: Equatable {
    let url: URL
    let range: ClosedRange<Double>
}

/// Round play and pause toggle left of the trim bar. Space toggles it while the trim bar is shown.
private struct PlayButton: View {
    let isPlaying: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            TablerIconView(isPlaying ? .pause : .play)
                .foregroundStyle(Color.avaAccentText)
                .frame(width: 32, height: 32)
                .background(Color.avaTint, in: Circle())
        }
        .buttonStyle(.plain)
        .keyboardShortcut(.space, modifiers: [])
        .help("Play / Pause (Space)")
        .accessibilityLabel(isPlaying ? "Pause" : "Play")
    }
}
