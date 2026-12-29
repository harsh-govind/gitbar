import SwiftUI

struct Row<Content: View>: View {
    var selected = false
    let action: () -> Void
    @ViewBuilder let content: Content
    @LocalState private var hover = false
    var body: some View {
        Button(action: action) {
            content.padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    selected
                        ? Color.accentColor.opacity(0.2) : Color.primary.opacity(hover ? 0.06 : 0),
                    in: RoundedRectangle(cornerRadius: Layout.controlRadius)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
    }
}
