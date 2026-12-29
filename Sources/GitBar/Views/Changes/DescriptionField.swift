import SwiftUI

struct DescriptionField: View {
    @EnvironmentObject var store: Store

    var body: some View {
        TextEditor(text: $store.details)
            .font(.body)
            .scrollContentBackground(.hidden)
            .padding(.horizontal, 3)
            .padding(.vertical, 6)
            .frame(height: 64)
            .modifier(FieldBox())
            .overlay(alignment: .topLeading) { placeholder }
            .accessibilityLabel("Description")
    }

    @ViewBuilder private var placeholder: some View {
        if store.details.isEmpty {
            Text("Description")
                .foregroundStyle(.tertiary)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .allowsHitTesting(false)
        }
    }
}
