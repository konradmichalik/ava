import SwiftUI

/// Two handles over the video's duration and a playhead. VoiceOver gets two plain sliders instead.
struct TrimBar: View {
    @Binding var range: ClosedRange<Double>
    let duration: Double
    /// Source seconds of the frame on screen.
    let playhead: Double
    /// Called with the source second under a handle while it is dragged, then once when the drag ends.
    let onScrub: (Double) -> Void
    let onScrubEnd: () -> Void

    private let handleWidth: CGFloat = 10
    private let minimumLength = 0.1
    private let keyStep = 0.1
    private let space = "trimBar"

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geometry in
                let width = max(geometry.size.width - handleWidth, 1)
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.quaternary)
                        .frame(height: 6)
                    Rectangle()
                        .fill(Color.avaAccent.opacity(0.35))
                        .frame(width: x(range.upperBound, width) - x(range.lowerBound, width), height: 6)
                        .offset(x: x(range.lowerBound, width) + handleWidth / 2)
                    handle(at: x(range.lowerBound, width), width: width, isStart: true)
                    handle(at: x(range.upperBound, width), width: width, isStart: false)
                    RoundedRectangle(cornerRadius: 1)
                        .fill(.primary)
                        .frame(width: 2, height: 18)
                        .offset(x: x(playhead, width) + handleWidth / 2 - 1)
                        .allowsHitTesting(false)
                }
                .frame(maxHeight: .infinity)
                .coordinateSpace(name: space)
            }
            .frame(height: 28)
            labels
        }
        // A drag cut short by the bar disappearing never reports its end, which would leave the player in scrub mode.
        .onDisappear(perform: onScrubEnd)
        .accessibilityRepresentation {
            Slider(value: startBinding, in: 0...duration) { Text("Trim start") }
                .accessibilityValue(Formatting.time(range.lowerBound))
            Slider(value: endBinding, in: 0...duration) { Text("Trim end") }
                .accessibilityValue("\(Formatting.time(range.upperBound)), \(Formatting.time(range.upperBound - range.lowerBound)) selected")
        }
    }

    private var labels: some View {
        HStack {
            Text(Formatting.time(range.lowerBound))
            Spacer()
            Text(selectionLabel)
                .foregroundStyle(.primary)
            Spacer()
            Text(Formatting.time(range.upperBound))
        }
        .font(.system(size: 11).monospacedDigit())
        .foregroundStyle(.secondary)
    }

    private var selectionLabel: String {
        let selected = "\(Formatting.time(range.upperBound - range.lowerBound)) selected"
        return "\(selected) · now \(Formatting.time(playhead))"
    }

    private func handle(at position: CGFloat, width: CGFloat, isStart: Bool) -> some View {
        RoundedRectangle(cornerRadius: 3)
            .fill(Color.avaAccent)
            .frame(width: handleWidth, height: 24)
            .contentShape(Rectangle().inset(by: -8))
            .offset(x: position)
            // Measured in the bar's space: the handle's own space moves with its offset.
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named(space)).onChanged { value in
                let seconds = Double(min(max(value.location.x - handleWidth / 2, 0), width) / width) * duration
                (isStart ? startBinding : endBinding).wrappedValue = seconds
                onScrub(isStart ? range.lowerBound : range.upperBound)
            }.onEnded { _ in onScrubEnd() })
            .focusable()
            .onKeyPress(.leftArrow) { nudge(isStart: isStart, by: -keyStep) }
            .onKeyPress(.rightArrow) { nudge(isStart: isStart, by: keyStep) }
            .help(isStart ? "Trim start" : "Trim end")
    }

    private func nudge(isStart: Bool, by delta: Double) -> KeyPress.Result {
        let binding = isStart ? startBinding : endBinding
        binding.wrappedValue += delta
        return .handled
    }

    private func x(_ seconds: Double, _ width: CGFloat) -> CGFloat {
        guard duration > 0 else { return 0 }
        return CGFloat(seconds / duration) * width
    }

    private var startBinding: Binding<Double> {
        Binding(
            get: { range.lowerBound },
            set: { range = min(max($0, 0), range.upperBound - minimumLength)...range.upperBound }
        )
    }

    private var endBinding: Binding<Double> {
        Binding(
            get: { range.upperBound },
            set: { range = range.lowerBound...max(min($0, duration), range.lowerBound + minimumLength) }
        )
    }
}
