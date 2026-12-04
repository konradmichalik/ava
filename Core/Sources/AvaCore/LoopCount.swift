import Foundation

/// How often the animation plays. Each encoder counts differently, the mappings below translate.
public enum LoopCount: Codable, Equatable, Hashable, Sendable {
    case forever
    case plays(Int)

    /// libavif: `n` means `n + 1` plays, -1 (`AVIF_REPETITION_COUNT_INFINITE`) loops forever.
    var avifRepetitionCount: Int32 {
        switch self {
        case .forever: -1
        case .plays(let count): Int32(max(count, 1) - 1)
        }
    }

    /// libwebp: 0 loops forever, otherwise the number of plays.
    var webpLoopCount: Int32 {
        switch self {
        case .forever: 0
        case .plays(let count): Int32(max(count, 1))
        }
    }

    /// gifski: 0 loops forever, negative disables looping, otherwise the number of repeats.
    var gifskiRepeat: Int16 {
        switch self {
        case .forever: 0
        case .plays(let count): count <= 1 ? -1 : Int16(min(count - 1, Int(Int16.max)))
        }
    }
}
