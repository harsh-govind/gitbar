import SwiftUI

struct ErrorBanner: View {
    @EnvironmentObject var store: Store
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            ScrollView {
                Text(text)
                    .font(.callout)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: 90).fixedSize(horizontal: false, vertical: true)
            Button {
                store.copy(text)
            } label: {
                Image(systemName: "doc.on.doc")
            }
            .buttonStyle(IconButton())
            .help("Copy")
            .accessibilityLabel("Copy error")
            Button {
                store.error = nil
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(IconButton())
            .help("Dismiss")
            .accessibilityLabel("Dismiss error")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.12))
        .overlay(alignment: .bottom) { Divider() }
    }
}
