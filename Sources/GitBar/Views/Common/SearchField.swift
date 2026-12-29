import SwiftUI

struct SearchField: View {
    let prompt: String
    @Binding var text: String
    var autofocus = false
    @FocusState private var focused: Bool
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField(prompt, text: $text)
                .textFieldStyle(.plain)
                .focused($focused)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear")
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 26)
        .background(
            .primary.opacity(0.06),
            in: RoundedRectangle(cornerRadius: Layout.controlRadius)
        )
        .onAppear { if autofocus { DispatchQueue.main.async { focused = true } } }
    }
}
