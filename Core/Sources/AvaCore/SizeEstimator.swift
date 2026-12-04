import Foundation

/// Live size estimate: encode a short sample from the middle of the trimmed range, scale by frame count.
public enum SizeEstimator {
    public static let sampleLength = 1.5

    public static func sampleRange(start: Double, end: Double) -> (start: Double, end: Double) {
        guard end - start > sampleLength else { return (start, end) }
        let middle = (start + end) / 2
        return (middle - sampleLength / 2, middle + sampleLength / 2)
    }

    public static func extrapolate(sampleBytes: Int, sampleFrames: Int, totalFrames: Int) -> Int {
        guard sampleFrames > 0 else { return 0 }
        return Int((Double(sampleBytes) * Double(totalFrames) / Double(sampleFrames)).rounded())
    }
}
