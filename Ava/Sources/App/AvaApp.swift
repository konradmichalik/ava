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

/// Owns the state, so Finder "Open With", the Finder service and Dock drops reach it before the window exists.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let state = AppState()

    /// Registered before launch finishes, so a service request that launches Ava is not dropped.
    func applicationWillFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = self
        FieldFocusRelease.install()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first else { return }
        state.open(url)
    }

    /// Finder service "Open in Ava" (`NSServices` in Info.plist), shown when right-clicking a video.
    @objc func openVideo(_ pasteboard: NSPasteboard, userData: String, error: NSErrorPointer) {
        let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL]
        guard let url = urls?.first else { return }
        state.open(url)
        NSApp.activate()
        // Activation is only a request since macOS 14, so the window is brought forward as well.
        for window in NSApp.windows where window.canBecomeMain {
            window.deminiaturize(nil)
            window.makeKeyAndOrderFront(nil)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
