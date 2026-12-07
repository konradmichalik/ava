import SwiftUI

/// A tooltip that opens after a short hover or on keyboard focus, unlike `.help`, which only reacts to the pointer.
/// It is a popover, so the inspector's scroll view cannot clip it.
private struct AvaTooltip: ViewModifier {
    let text: String
    @State private var isShown = false
    @State private var pending: Task<Void, Never>?
    @FocusState private var isFocused: Bool

    func body(content: Content) -> some View {
        content
            .focused($isFocused)
            .accessibilityHint(text)
            .onKeyPress(.escape) {
                guard isShown else { return .ignored }
                isShown = false
                return .handled
            }
            .onHover { hovering in
                pending?.cancel()
                guard hovering, !text.isEmpty else {
                    isShown = false
                    return
                }
                pending = Task {
                    try? await Task.sleep(for: .milliseconds(500))
                    guard !Task.isCancelled else { return }
                    isShown = true
                }
            }
            .onChange(of: isFocused) { _, focused in isShown = focused }
            .onDisappear {
                pending?.cancel()
                isShown = false
            }
            .popover(isPresented: $isShown, arrowEdge: .top) {
                Text(text)
                    .font(.system(size: 11))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 220, alignment: .leading)
                    .padding(8)
            }
    }
}

extension View {
    func avaTooltip(_ text: String) -> some View {
        modifier(AvaTooltip(text: text))
    }
}
