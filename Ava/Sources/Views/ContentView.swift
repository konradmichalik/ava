import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var state: AppState
    @State private var isTargeted = false

    var body: some View {
        Group {
            switch state.phase {
            case .empty: DropZoneView()
            case .loading: ProgressView("Opening video…")
            case .ready: EditorView()
            }
        }
        .frame(minWidth: 960, minHeight: 600)
        .navigationTitle(state.videoURL?.lastPathComponent ?? "Ava")
        .overlay {
            if isTargeted {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(Color.avaAccent, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                    .background(Color.avaTint.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
                    .overlay(Text("Drop to open in Ava").font(.system(size: 15, weight: .semibold)))
                    .padding(8)
                    .allowsHitTesting(false)
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $isTargeted) { providers in
            guard let provider = providers.first else { return false }
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                guard let url else { return }
                Task { @MainActor in state.open(url) }
            }
            return true
        }
        .sheet(item: $state.preview) { preview in
            FormatPreviewSheet(preview: preview) { state.closePreview() }
        }
        .alert("Something went wrong", isPresented: errorShown) {
            Button("OK") { state.errorMessage = nil }
        } message: {
            Text(state.errorMessage ?? "")
        }
        .tint(Color.avaAccent)
    }

    private var errorShown: Binding<Bool> {
        Binding(get: { state.errorMessage != nil }, set: { if !$0 { state.errorMessage = nil } })
    }
}

private struct DropZoneView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        VStack(spacing: 12) {
            TablerIconView(.upload, size: 32)
                .foregroundStyle(Color.avaAccentText)
                .frame(width: 64, height: 64)
                .background(Color.avaTint, in: RoundedRectangle(cornerRadius: 14))
            Text("Drop a video")
                .font(.system(size: 15, weight: .semibold))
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
            .tint(Color.avaAccentStrong)
            Text("or ⌘O, or Finder “Open With”")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.secondary.opacity(0.35), style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
        )
        .padding(EdgeInsets(top: 4, leading: 16, bottom: 16, trailing: 16))
    }
}

private struct EditorView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 12) {
                if let url = state.videoURL, let info = state.info {
                    ZStack {
                        LoopingPlayerView(url: url, range: state.trim, speed: state.preferences.speed)
                        CropOverlay(crop: $state.crop, videoSize: info.size, aspect: state.cropAspect, isEditing: state.isCropping)
                    }
                    .background(.black)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    if state.isCropping {
                        CropToolbar()
                            .frame(height: 50)
                    } else {
                        TrimBar(range: $state.trim, duration: info.duration)
                            .frame(height: 50)
                    }
                }
            }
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
}
