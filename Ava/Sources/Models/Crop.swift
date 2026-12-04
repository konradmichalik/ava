import CoreGraphics

/// Aspect presets for the crop overlay. Rects are normalized (0...1) with a top-left origin.
enum CropAspect: String, CaseIterable, Identifiable {
    case free
    case square
    case fourThree
    case sixteenNine
    case nineSixteen

    var id: String { rawValue }

    var title: String {
        switch self {
        case .free: "Free"
        case .square: "1:1"
        case .fourThree: "4:3"
        case .sixteenNine: "16:9"
        case .nineSixteen: "9:16"
        }
    }

    /// Width over height in pixels, nil for free.
    var ratio: Double? {
        switch self {
        case .free: nil
        case .square: 1
        case .fourThree: 4.0 / 3.0
        case .sixteenNine: 16.0 / 9.0
        case .nineSixteen: 9.0 / 16.0
        }
    }

    /// The largest centered rect with this aspect.
    func centeredRect(videoSize: CGSize) -> CGRect {
        guard let ratio, videoSize.width > 0, videoSize.height > 0 else { return .fullFrame }
        let videoRatio = videoSize.width / videoSize.height
        let width = min(1, ratio / videoRatio)
        let height = min(1, videoRatio / ratio)
        return CGRect(x: (1 - width) / 2, y: (1 - height) / 2, width: width, height: height)
    }
}

/// Pure geometry behind the crop overlay's drag gestures.
enum CropEditing {
    static let minimumSize = 0.05

    static func move(_ rect: CGRect, by delta: CGSize) -> CGRect {
        let x = min(max(rect.minX + delta.width, 0), 1 - rect.width)
        let y = min(max(rect.minY + delta.height, 0), 1 - rect.height)
        return CGRect(x: x, y: y, width: rect.width, height: rect.height)
    }

    /// Drags the bottom-right corner to `corner`; the top-left corner stays put.
    static func resize(_ rect: CGRect, corner: CGPoint, aspect: CropAspect, videoSize: CGSize) -> CGRect {
        var width = min(max(corner.x - rect.minX, minimumSize), 1 - rect.minX)
        var height = min(max(corner.y - rect.minY, minimumSize), 1 - rect.minY)
        if let ratio = aspect.ratio, videoSize.height > 0 {
            // Normalized height that matches `width` at this pixel ratio, then shrink whichever overflows.
            let normalizedRatio = ratio * videoSize.height / videoSize.width
            height = width / normalizedRatio
            if rect.minY + height > 1 {
                height = 1 - rect.minY
                width = height * normalizedRatio
            }
        }
        return CGRect(x: rect.minX, y: rect.minY, width: width, height: height)
    }
}
