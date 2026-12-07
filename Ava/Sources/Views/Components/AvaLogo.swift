import SwiftUI

/// The app mark: violet squircle, two dots (first and last frame) and Play turned into a smile.
/// Drawn on the design board's 128-unit grid and scaled, so it stays crisp from 14 to 96 pt.
struct AvaLogo: View {
    var size: CGFloat = 96
    /// Plays the launch sequence once: tile pops in, dots follow, smile drops in, both dots blink.
    var animatesOnAppear = false
    /// Blinks both dots every few seconds for as long as the view is on screen. Static with Reduce Motion.
    var blinksContinuously = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = launchPlayed ? Phase.done : Phase.hidden
    @State private var isBlinking = false
    /// The launch sequence runs once per app run, not every time the empty window comes back.
    private static var launchPlayed = false

    var body: some View {
        let shown = isAnimated ? phase : .done
        ZStack {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(Color.avaAccent)
                .scaleEffect(shown >= .tile ? 1 : 0.5)
                .rotationEffect(.degrees(shown >= .tile ? 0 : -12))
                .opacity(shown >= .tile ? 1 : 0)
            dot(x: 40, isVisible: shown >= .firstDot, isBlinking: shown == .blink || isBlinking)
            dot(x: 88, isVisible: shown >= .secondDot, isBlinking: shown == .blink || isBlinking)
            Smile()
                .fill(Color.avaLogoInk)
                .overlay(Smile().stroke(Color.avaLogoInk, style: StrokeStyle(lineWidth: 8, lineJoin: .round)))
                .offset(y: shown >= .smile ? 0 : -26)
                .scaleEffect(shown >= .smile ? 1 : 0.4)
                .opacity(shown >= .smile ? 1 : 0)
        }
        .frame(width: 128, height: 128)
        .scaleEffect(size / 128)
        .frame(width: size, height: size)
        .accessibilityHidden(true)
        .task { await playLaunchSequence() }
        .task(id: reduceMotion) { await blinkForever() }
    }

    private func blinkForever() async {
        guard blinksContinuously, !reduceMotion else { return }
        let blink = Animation.easeInOut(duration: 0.07)
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(2.4))
            withAnimation(blink) { isBlinking = true }
            try? await Task.sleep(for: .seconds(0.12))
            withAnimation(blink) { isBlinking = false }
        }
    }

    private var isAnimated: Bool {
        animatesOnAppear && !reduceMotion
    }

    private func dot(x: CGFloat, isVisible: Bool, isBlinking: Bool) -> some View {
        Circle()
            .fill(Color.avaLogoInk)
            .frame(width: 24, height: 24)
            .scaleEffect(x: 1, y: isBlinking ? 0.1 : 1)
            .scaleEffect(isVisible ? 1 : 0)
            .position(x: x, y: 50)
    }

    /// About 0.9 s in total, matching the Logo board.
    private func playLaunchSequence() async {
        guard isAnimated, !Self.launchPlayed else { return }
        Self.launchPlayed = true
        let pop = Animation.spring(duration: 0.3, bounce: 0.4)
        let blink = Animation.easeInOut(duration: 0.07)
        let steps = [
            Step(phase: .tile, delay: 0, animation: pop),
            Step(phase: .firstDot, delay: 0.15, animation: pop),
            Step(phase: .secondDot, delay: 0.1, animation: pop),
            Step(phase: .smile, delay: 0.1, animation: pop),
            Step(phase: .blink, delay: 0.3, animation: blink),
            Step(phase: .done, delay: 0.08, animation: blink)
        ]
        for step in steps {
            try? await Task.sleep(for: .seconds(step.delay))
            withAnimation(step.animation) { phase = step.phase }
        }
    }

    private struct Step {
        let phase: Phase
        let delay: Double
        let animation: Animation
    }

    private enum Phase: Int, Comparable {
        case hidden, tile, firstDot, secondDot, smile, blink, done

        static func < (lhs: Phase, rhs: Phase) -> Bool {
            lhs.rawValue < rhs.rawValue
        }
    }
}

/// The downward Play triangle, in the 128-unit grid of the tile.
private struct Smile: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: 46, y: 74))
            path.addLine(to: CGPoint(x: 82, y: 74))
            path.addLine(to: CGPoint(x: 64, y: 102))
            path.closeSubpath()
        }
    }
}
