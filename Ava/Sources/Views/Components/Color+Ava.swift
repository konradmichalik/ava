import AppKit
import SwiftUI

/// Ava's only accent colours. Everything else is a system semantic colour. Values and contrast: docs/design/rules.md.
extension Color {
    static let avaAccent = Color(light: 0x5B3FD9, dark: 0xA897FF)
    static let avaTint = Color(light: 0xECE7FF, dark: 0x2E2650)
    static let avaAccentText = Color(light: 0x4B32B8, dark: 0xC3B8FF)
    static let avaAccentStrong = Color(light: 0x4B32B8, dark: 0x5B3FD9)
    /// Dots and smile on the logo tile: white on violet, dark ink on the light violet of dark mode.
    static let avaLogoInk = Color(light: 0xFFFFFF, dark: 0x17141F)
    static let avaGridDot = Color(light: 0xDCD4F8, dark: 0x3A3166)
    static let avaDropBorder = Color(light: 0xE2DCFA, dark: 0x3A3166)

    init(light: UInt32, dark: UInt32) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(hex: isDark ? dark : light)
        })
    }
}

private extension NSColor {
    convenience init(hex: UInt32) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
