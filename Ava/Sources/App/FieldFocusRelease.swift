import AppKit

/// A click anywhere outside a text field ends its editing, which SwiftUI controls and the AppKit player do not do on their own.
@MainActor
enum FieldFocusRelease {
    private static var monitor: Any?

    static func install() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
            MainActor.assumeIsolated {
                release(for: event)
            }
            return event
        }
    }

    private static func release(for event: NSEvent) {
        guard let window = event.window,
              let editor = window.firstResponder as? NSTextView, editor.isFieldEditor,
              let field = editor.delegate as? NSView else { return }
        let hit = window.contentView?.hitTest(event.locationInWindow)
        if hit?.isDescendant(of: field) != true {
            window.makeFirstResponder(nil)
        }
    }
}
