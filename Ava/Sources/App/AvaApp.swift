import AppKit
import SwiftUI

@main
struct AvaApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("Ava", id: "main") {
            ContentView()
                .environmentObject(appDelegate.state)
        }
        .windowToolbarStyle(.unifiedCompact)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Open Video…") { appDelegate.state.showOpenPanel() }
                    .keyboardShortcut("o")
            }
            CommandGroup(replacing: .saveItem) {
                Button("Export…") { appDelegate.state.export() }
                    .keyboardShortcut("s")
            }
        }
    }
}

/// Owns the state, so Finder "Open With" and Dock drops reach it before the window exists.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let state = AppState()

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first else { return }
        state.open(url)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
