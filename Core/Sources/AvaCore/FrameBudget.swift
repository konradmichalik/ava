import Foundation

/// Rendered frames stay in memory as RGBA until every encoder is done, so the selection has to fit.
public enum FrameBudget {
    private static let floorBytes = 2 << 30

    /// Two fifths of the physical memory leave room for the encoders, which buffer on their own.
    public static func limit(physicalMemory: UInt64 = ProcessInfo.processInfo.physicalMemory) -> Int {
        max(floorBytes, Int(physicalMemory / 5 * 2))
    }

    public static func bytes(frames: Int, width: Int, height: Int) -> Int {
        frames * width * height * 4
    }

    public static func check(frames: Int, width: Int, height: Int, limit: Int = limit()) throws {
        let needed = bytes(frames: frames, width: width, height: height)
        guard needed <= limit else { throw EncodingError.tooLarge(neededBytes: needed, limitBytes: limit) }
    }
}
