import SwiftUI

struct Field: View {
    let label: String
    @Binding var text: String
    var prompt = "", focus = false
    @FocusState private var focused: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.callout)
            TextField("", text: $text, prompt: Text(prompt))
                .textFieldStyle(.roundedBorder)
                .focused($focused)
                .accessibilityLabel(label)
        }.onAppear { if focus { DispatchQueue.main.async { focused = true } } }
    }
}
