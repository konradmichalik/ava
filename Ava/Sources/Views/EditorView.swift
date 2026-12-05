import AvaCore
import SwiftUI

/// Stage left (video, playback, trim or crop), inspector right.
struct EditorView: View {
    @EnvironmentObject private var state: AppState
    @StateObject private var playback = Playback()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            stage
                .padding(EdgeInsets(top: 4, leading: 16, bottom: 16, trailing: 16))
            Divider()
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        OutputSection()
                        FormatsSection()
                    }
                    .padding(16)
                }
                Divider()
                ExportBar()
            }
            .frame(width: 340)
            .background(.background.secondary)
        }
    }

    @ViewBuilder
    private var stage: some View {
        if let url = state.videoURL, let info = state.info {
            VStack(spacing: 12) {
                ZStack {
                    LoopingPlayerView(player: playback.player)
                    CropOverlay(crop: $state.crop, videoSize: info.size, aspect: state.cropAspect, isEditing: state.isCropping)
                    if !state.isCropping {
                        // Mouse shortcut on top of the AppKit player; the play button stays the accessible control.
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture { playback.toggle() }
                            .help(playback.isPlaying ? "Click to pause" : "Click to play")
                            .accessibilityHidden(true)
                    }
                }
                .background(.black)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                if let result = state.lastExport, !state.isCropping {
                    ExportDonePill(result: result, original: state.trimmedSourceBytes)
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
                            onScrubEnd: { playback.endScrub(url: url, range: state.trim) }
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

/// Violet confirmation under the video after an export, measured against the original file.
private struct ExportDonePill: View {
    let result: ExportResult
    let original: Int

    var body: some View {
        HStack(spacing: 8) {
            TablerIconView(.circleCheck, size: 20)
                .foregroundStyle(Color.avaAccentText)
            Text(message)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.avaAccentText)
        }
        .padding(.leading, 8)
        .padding(.trailing, 16)
        .frame(height: 36)
        .background(Color.avaTint, in: Capsule())
        .accessibilityElement(children: .combine)
    }

    private var message: String {
        let files = Formatting.files(result.plan.formats.count)
        guard original > 0, let smallest = result.sizes.values.min() else { return "Done! \(files)" }
        let saving = 1 - Formatting.share(smallest, of: original)
        guard saving > 0 else { return "Done! \(files)" }
        return "Done! \(files), \(Formatting.percent(saving, digits: 0)) smaller than the original"
    }
}
