import AVFoundation
import SwiftUI

/// Dims everything outside the crop. While editing, the rect moves by dragging and resizes at its corner.
struct CropOverlay: View {
    @Binding var crop: CGRect
    let videoSize: CGSize
    let aspect: CropAspect
    let isEditing: Bool

    @State private var dragStart: CGRect?

    var body: some View {
        GeometryReader { geometry in
            let frame = AVMakeRect(aspectRatio: videoSize, insideRect: CGRect(origin: .zero, size: geometry.size))
            let rect = denormalize(crop, in: frame)
            ZStack(alignment: .topLeading) {
                Path { path in
                    path.addRect(frame)
                    path.addRect(rect)
                }
                .fill(.black.opacity(isEditing ? 0.5 : 0.35), style: FillStyle(eoFill: true))
                .allowsHitTesting(false)

                if isEditing {
                    Rectangle()
                        .strokeBorder(Color.white, lineWidth: 1.5)
                        .background(Color.white.opacity(0.001))
                        .frame(width: rect.width, height: rect.height)
                        .offset(x: rect.minX, y: rect.minY)
                        .gesture(moveGesture(frame: frame))
                        .pointerStyle(dragStart == nil ? .grabIdle : .grabActive)
                        .accessibilityLabel("Crop area")
                    ThirdsGrid()
                        .stroke(Color.white.opacity(0.5), lineWidth: 0.5)
                        .frame(width: rect.width, height: rect.height)
                        .offset(x: rect.minX, y: rect.minY)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    Circle()
                        .fill(Color.white)
                        .overlay(Circle().strokeBorder(Color.avaAccent, lineWidth: 2))
                        .frame(width: 16, height: 16)
                        .contentShape(Circle().inset(by: -10))
                        .offset(x: rect.maxX - 8, y: rect.maxY - 8)
                        .gesture(resizeGesture(frame: frame))
                        .pointerStyle(dragStart == nil ? .grabIdle : .grabActive)
                        .help("Drag to resize the crop")
                        .accessibilityLabel("Crop corner")
                }
            }
        }
    }

    private func moveGesture(frame: CGRect) -> some Gesture {
        DragGesture()
            .onChanged { value in
                let start = dragStart ?? crop
                dragStart = start
                let delta = CGSize(width: value.translation.width / frame.width, height: value.translation.height / frame.height)
                crop = CropEditing.move(start, by: delta)
            }
            .onEnded { _ in dragStart = nil }
    }

    private func resizeGesture(frame: CGRect) -> some Gesture {
        DragGesture(coordinateSpace: .local)
            .onChanged { value in
                let start = dragStart ?? crop
                dragStart = start
                let corner = CGPoint(
                    x: start.maxX + value.translation.width / frame.width,
                    y: start.maxY + value.translation.height / frame.height
                )
                crop = CropEditing.resize(start, corner: corner, aspect: aspect, videoSize: videoSize)
            }
            .onEnded { _ in dragStart = nil }
    }

    private func denormalize(_ rect: CGRect, in frame: CGRect) -> CGRect {
        CGRect(
            x: frame.minX + rect.minX * frame.width,
            y: frame.minY + rect.minY * frame.height,
            width: rect.width * frame.width,
            height: rect.height * frame.height
        )
    }
}

/// Rule-of-thirds guides inside the crop frame.
private struct ThirdsGrid: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            for third in [1.0 / 3, 2.0 / 3] {
                path.move(to: CGPoint(x: rect.width * third, y: 0))
                path.addLine(to: CGPoint(x: rect.width * third, y: rect.height))
                path.move(to: CGPoint(x: 0, y: rect.height * third))
                path.addLine(to: CGPoint(x: rect.width, y: rect.height * third))
            }
        }
    }
}
