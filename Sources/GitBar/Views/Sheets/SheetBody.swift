import SwiftUI

struct SheetBody<C: View, A: View>: View {
    @EnvironmentObject var store: Store
    let title: String
    var message: String? = nil
    @ViewBuilder let content: C
    @ViewBuilder let actions: A
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.title3.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            if let message {
                Text(message)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            content
            HStack {
                Spacer()
                Button("Cancel") { store.sheet = nil }
                actions
            }
            .controlSize(.large)
            .padding(.top, 4)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
