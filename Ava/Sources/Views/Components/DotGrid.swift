import SwiftUI

/// Decorative dots every 24 pt, hidden in the middle so the text stays calm.
struct DotGrid: View {
    var body: some View {
        Canvas { context, size in
            let spacing: CGFloat = 24
            for row in stride(from: spacing / 2, to: size.height, by: spacing) {
                for column in stride(from: spacing / 2, to: size.width, by: spacing) {
                    let dot = CGRect(x: column - 1.5, y: row - 1.5, width: 3, height: 3)
                    context.fill(Path(ellipseIn: dot), with: .color(.avaGridDot))
                }
            }
        }
        .mask(EllipticalGradient(stops: [.init(color: .clear, location: 0.22), .init(color: .black, location: 0.7)]))
        .accessibilityHidden(true)
    }
}
