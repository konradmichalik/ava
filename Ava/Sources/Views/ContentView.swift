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
        .navigationTitle(title)
        .toolbar(removing: .title)
        .toolbar {
            // macOS 26 puts toolbar items on a glass capsule; the title is plain text like a window title.
            // The API ships with the macOS 26 SDK (Swift 6.2), so Xcode 16 must not see it at all.
            #if compiler(>=6.2)
            if #available(macOS 26, *) {
                ToolbarItem(placement: .principal) { windowTitle }
                    .sharedBackgroundVisibility(.hidden)
            } else {
                ToolbarItem(placement: .principal) { windowTitle }
            }
            #else
            ToolbarItem(placement: .principal) { windowTitle }
            #endif
        }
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

    private var windowTitle: some View {
        HStack(spacing: 6) {
            AvaLogo(size: 14)
            Text(title).font(.system(size: 13, weight: .semibold))
        }
        .fixedSize()
    }

    private var title: String {
        state.videoURL?.lastPathComponent ?? "Ava"
    }

    private var errorShown: Binding<Bool> {
        Binding(get: { state.errorMessage != nil }, set: { if !$0 { state.errorMessage = nil } })
    }
}
