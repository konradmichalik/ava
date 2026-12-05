import SwiftUI

/// Segmented choice in the house style: grey capsule track, the selected segment in tint with bold accent text.
/// The native control fills the selection with the accent and sizes itself, which overflowed the inspector.
struct AvaSegmented<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let options: [(value: Value, label: String)]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                segment(option.value, label: option.label)
            }
        }
        .padding(2)
        .background(.quaternary, in: Capsule())
        .fixedSize()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }

    private func segment(_ value: Value, label: String) -> some View {
        let isSelected = value == selection
        return Button {
            selection = value
        } label: {
            Text(label)
                .font(.system(size: 11, weight: isSelected ? .bold : .regular))
                .foregroundStyle(isSelected ? Color.avaAccentText : Color.primary)
                .padding(.vertical, 3)
                .padding(.horizontal, 10)
                .background(isSelected ? Color.avaTint : Color.clear, in: Capsule())
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
