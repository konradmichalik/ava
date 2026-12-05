import Foundation

enum Formatting {
    static func bytes(_ count: Int) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(count), countStyle: .file)
    }

    /// Fraction of the original file. 1 when the original size is unknown, so nothing claims a saving.
    static func share(_ bytes: Int, of original: Int) -> Double {
        original > 0 ? Double(bytes) / Double(original) : 1
    }

    static func percent(_ fraction: Double, digits: Int = 1) -> String {
        fraction.formatted(.percent.precision(.fractionLength(digits)))
    }

    /// Tooltip on a format size: "412 KB of 18,4 MB" over "2,2 % of the original · 97,8 % smaller".
    static func comparison(_ size: Int, original: Int) -> String {
        let share = share(size, of: original)
        let change = share <= 1 ? "\(percent(1 - share)) smaller" : "\(percent(share - 1)) larger"
        return "\(bytes(size)) of \(bytes(original))\n\(percent(share)) of the original · \(change)"
    }

    static func files(_ count: Int) -> String {
        count == 1 ? "1 file" : "\(count) files"
    }

    /// `1:05.3` for trim labels, tenths because trimming works at that precision.
    static func time(_ seconds: Double) -> String {
        let clamped = max(seconds, 0)
        let minutes = Int(clamped) / 60
        let rest = clamped - Double(minutes * 60)
        return String(format: "%d:%04.1f", minutes, rest)
    }
}
