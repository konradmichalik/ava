import Foundation

public enum OutputFormat: String, CaseIterable, Codable, Sendable, Identifiable {
    case avif
    case webp
    case gif

    public var id: String { rawValue }

    public var fileExtension: String { rawValue }

    public var mimeType: String { "image/\(rawValue)" }

    public var displayName: String {
        switch self {
        case .avif: "AVIF"
        case .webp: "WebP"
        case .gif: "GIF"
        }
    }
}
