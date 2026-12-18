import SwiftUI

/// Indeterminate progress in the accent colour, which the native macOS spinner ignores. Static with Reduce Motion.
struct AvaSpinner: View {
    var size: CGFloat = 14
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let secondsPerTurn = 0.9

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let turn = context.date.timeIntervalSinceReferenceDate / Self.secondsPerTurn
            ZStack {
                Circle().stroke(.quaternary, lineWidth: 2)
                Circle()
                    .trim(from: 0, to: 0.7)
                    .stroke(Color.avaAccent, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .rotationEffect(.degrees(reduceMotion ? 0 : turn.truncatingRemainder(dividingBy: 1) * 360))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
