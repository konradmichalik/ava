import SwiftUI

/// Tabler Icons (MIT), outline unless named `-filled`, bundled as template image sets in `Assets.xcassets/Icons`.
/// Regenerate with `scripts/fetch-tabler-icons.sh`; the raw value is the asset name.
enum TablerIcon: String, CaseIterable {
    case reset = "arrow-back-up"
    case arrowsHorizontal = "arrows-horizontal"
    case bolt
    case chevronDown = "chevron-down"
    case chevronRight = "chevron-right"
    case clock
    case copy
    case crop
    case eye
    case export = "file-export"
    case folder
    case folderOpen = "folder-open"
    case movie
    case photo
    case loop = "repeat"
    case stack = "stack-2"
    case pause = "player-pause-filled"
    case play = "player-play-filled"
}

/// A bundled icon at an explicit size. Decorative by default: it sits next to a word that carries the label.
struct TablerIconView: View {
    let icon: TablerIcon
    var size: CGFloat = 16

    init(_ icon: TablerIcon, size: CGFloat = 16) {
        self.icon = icon
        self.size = size
    }

    var body: some View {
        Image(icon.rawValue)
            .renderingMode(.template)
            .resizable()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// Icon plus word, the default button label (design rule: icons sit next to a word).
struct TablerLabel: View {
    let title: String
    let icon: TablerIcon

    init(_ title: String, icon: TablerIcon) {
        self.title = title
        self.icon = icon
    }

    var body: some View {
        HStack(spacing: 5) {
            TablerIconView(icon)
            Text(title)
        }
    }
}
