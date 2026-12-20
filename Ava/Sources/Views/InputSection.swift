import AvaCore
import SwiftUI

/// What the source video is, read only: the starting point the savings in the format rows refer to.
struct InputSection: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        if let info = state.info, state.exportRun != nil || state.lastExport != nil {
            SectionCard(title: "Input", spacing: 0, verticalPadding: 12) {
                Text("\(container) · \(Int(info.size.width)) × \(Int(info.size.height)) px · \(clip(info))")
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        } else if let info = state.info {
            SectionCard(title: "Input", spacing: 0, verticalPadding: 4) {
                SettingRow(title: "Video", icon: .movie) {
                    value("\(container) · \(Int(info.size.width)) × \(Int(info.size.height)) px")
                }
                Divider()
                SettingRow(title: "Clip", icon: .clock) {
                    value(clip(info))
                }
            }
        }
    }

    private var container: String {
        state.videoURL?.pathExtension.uppercased() ?? ""
    }

    private func clip(_ info: VideoInfo) -> String {
        var parts = [Formatting.time(info.duration)]
        if info.frameRate > 0 {
            parts.append("\(info.frameRate.formatted(.number.precision(.fractionLength(0...1)))) fps")
        }
        if state.sourceBytes > 0 {
            parts.append(Formatting.bytes(state.sourceBytes))
        }
        return parts.joined(separator: " · ")
    }

    private func value(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13).monospacedDigit())
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.middle)
            .textSelection(.enabled)
    }
}
