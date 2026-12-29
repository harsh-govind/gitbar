import SwiftUI

struct DiffTools: View {
    @EnvironmentObject var store: Store

    var body: some View {
        HStack(spacing: 2) {
            tool(
                store.hidesWhitespace ? "Show whitespace changes" : "Hide whitespace changes",
                icon: "space",
                isOn: store.hidesWhitespace
            ) {
                store.hidesWhitespace.toggle()
            }
            tool(
                store.sideBySide ? "Show in one column" : "Show side by side",
                icon: "rectangle.split.2x1",
                isOn: store.sideBySide
            ) {
                store.sideBySide.toggle()
            }
        }
    }

    private func tool(
        _ title: String,
        icon: String,
        isOn: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: icon).foregroundStyle(isOn ? Color.accentColor : .secondary)
        }
        .buttonStyle(IconButton())
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
