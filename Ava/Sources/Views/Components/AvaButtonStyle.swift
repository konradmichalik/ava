import SwiftUI

extension View {
    /// The one filled action per window or sheet: strong accent capsule with white text.
    func avaPrimaryButton() -> some View {
        buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(Color.avaAccentStrong)
    }
}
