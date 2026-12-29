import SwiftUI

struct FieldBox: ViewModifier {
    func body(content: Content) -> some View {
        content.background(
            Color(nsColor: .textBackgroundColor).opacity(0.7),
            in: RoundedRectangle(cornerRadius: Layout.controlRadius)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Layout.controlRadius).strokeBorder(
                .primary.opacity(0.13)
            )
        )
    }
}
