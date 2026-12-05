import Foundation

/// Rendered frames stay in memory as RGBA until every encoder is done, so the selection has to fit.
public enum FrameBudget {
    public static let limitBytes = 2 << 30

    public static func bytes(frames: Int, width: Int, height: Int) -> Int {
        frames * width * height * 4
    }

    public static func check(frames: Int, width: Int, height: Int) throws {
        let needed = bytes(frames: frames, width: width, height: height)
        guard needed <= limitBytes else { throw EncodingError.tooLarge(neededBytes: needed) }
    }
}
