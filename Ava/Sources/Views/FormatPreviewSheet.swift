import AvaCore
import SwiftUI
import WebKit

/// The estimate sample at final settings, shown by WebKit at 100 %: the same decoder Safari uses.
struct FormatPreviewSheet: View {
    let preview: FormatPreview
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("\(preview.format.displayName) preview")
                    .font(.system(size: 13, weight: .semibold))
                Text("\(preview.width) × \(preview.height) px, sample \(Formatting.bytes(preview.bytes))")
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Done", action: close)
                    .avaPrimaryButton()
                    .keyboardShortcut(.defaultAction)
            }
            .padding(12)
            Divider()
            AnimatedImageView(fileURL: preview.fileURL)
                .frame(
                    minWidth: min(CGFloat(preview.width), 1000), idealWidth: CGFloat(preview.width),
                    minHeight: min(CGFloat(preview.height), 680), idealHeight: CGFloat(preview.height)
                )
        }
    }
}

private struct AnimatedImageView: NSViewRepresentable {
    let fileURL: URL

    func makeNSView(context: Context) -> WKWebView {
        let view = WKWebView()
        view.setValue(false, forKey: "drawsBackground")
        view.setAccessibilityLabel("Animated preview")
        return view
    }

    func updateNSView(_ view: WKWebView, context: Context) {
        let html = """
        <!doctype html><meta charset="utf-8">
        <style>
        html,body{margin:0;min-height:100%;display:grid;place-items:center;
        background:repeating-conic-gradient(#ccc 0 25%,#fff 0 50%) 0 0/16px 16px}
        img{display:block;image-rendering:auto}
        </style>
        <img src="\(fileURL.lastPathComponent)" alt="">
        """
        let page = fileURL.deletingPathExtension().appendingPathExtension("html")
        try? html.write(to: page, atomically: true, encoding: .utf8)
        view.loadFileURL(page, allowingReadAccessTo: fileURL.deletingLastPathComponent())
    }

    static func dismantleNSView(_ view: WKWebView, coordinator: ()) {
        guard let page = view.url else { return }
        try? FileManager.default.removeItem(at: page)
    }
}
