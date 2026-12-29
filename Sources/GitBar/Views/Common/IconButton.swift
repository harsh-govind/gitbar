import SwiftUI

struct IconButton: ButtonStyle {
    @LocalState private var hover = false
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration c: Configuration) -> some View {
        c.label.frame(width: 26, height: 26)
            .background(
                Color.primary.opacity(c.isPressed ? 0.14 : (hover && enabled ? 0.08 : 0)),
                in: RoundedRectangle(cornerRadius: Layout.controlRadius)
            )
            .contentShape(Rectangle())
            .opacity(enabled ? 1 : 0.4)
            .onHover { hover = $0 }
    }
}
