import CoreGraphics

/// Crop and output size for a source frame. `crop` is normalized (0...1) with a top-left origin,
/// as the UI draws it; `cropPixels` is in Core Image's bottom-left pixel space.
public struct OutputGeometry: Equatable, Sendable {
    public let cropPixels: CGRect
    public let outputWidth: Int
    public let outputHeight: Int

    public init(sourceSize: CGSize, crop: CGRect, targetWidth: Int?) {
        let unit = CGRect.fullFrame
        let clamped = crop.intersection(unit).isNull ? unit : crop.intersection(unit)
        cropPixels = CGRect(
            x: (clamped.minX * sourceSize.width).rounded(),
            y: ((1 - clamped.maxY) * sourceSize.height).rounded(),
            width: max((clamped.width * sourceSize.width).rounded(), 1),
            height: max((clamped.height * sourceSize.height).rounded(), 1)
        )

        let maxWidth = Int(cropPixels.width)
        let width = min(targetWidth ?? maxWidth, maxWidth)
        let height = Double(width) * cropPixels.height / cropPixels.width
        outputWidth = Self.even(Double(width))
        outputHeight = Self.even(height)
    }

    /// 4:2:0 encoders need even dimensions.
    private static func even(_ value: Double) -> Int {
        max(2, Int(value.rounded()) / 2 * 2)
    }
}
