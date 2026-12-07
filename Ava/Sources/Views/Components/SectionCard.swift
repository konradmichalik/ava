import SwiftUI

/// Uppercase 11pt label over a grouped card, as in Flick and Spark settings.
struct SectionCard<Content: View>: View {
    let title: String
    var spacing: CGFloat = 12
    var verticalPadding: CGFloat = 12
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .tracking(0.66)
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: spacing) {
                content
            }
            .padding(.horizontal, 12)
            .padding(.vertical, verticalPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.quaternary))
        }
    }
}

/// Title leading, control trailing, 32 pt high so rows line up across the card.
struct SettingRow<Control: View>: View {
    let title: String
    let icon: TablerIcon
    @ViewBuilder let control: Control

    var body: some View {
        HStack(spacing: 8) {
            TablerIconView(icon)
                .foregroundStyle(Color.avaAccent)
            Text(title)
                .font(.system(size: 13))
            Spacer(minLength: 12)
            control
        }
        .frame(height: 32)
    }
}
