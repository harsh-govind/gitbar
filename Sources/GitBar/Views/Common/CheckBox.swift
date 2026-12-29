import SwiftUI

struct CheckBox: View {
    let state: Store.Check
    let label: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(
                systemName: state == .on
                    ? "checkmark.square.fill" : (state == .mixed ? "minus.square.fill" : "square")
            )
            .font(.system(size: 14))
            .foregroundStyle(
                state == .off ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.accentColor)
            )
            .frame(width: 18, height: 20)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityValue(
            state == .on ? "checked" : (state == .mixed ? "partly checked" : "unchecked")
        )
    }
}
