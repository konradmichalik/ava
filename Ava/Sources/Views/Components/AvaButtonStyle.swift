import SwiftUI

extension View {
    /// The one filled action per window or sheet: strong accent capsule with white text.
    func avaPrimaryButton() -> some View {
        buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(Color.avaAccentStrong)
    }

    /// The secondary button look as a plain view, so a `Menu` and a `Button` can share one stretchable shape.
    func avaSecondaryChrome() -> some View {
        frame(maxWidth: .infinity, minHeight: 28)
            .background(Color(nsColor: .controlBackgroundColor), in: Capsule())
            .overlay(Capsule().strokeBorder(.quaternary))
            .contentShape(Capsule())
    }
}
