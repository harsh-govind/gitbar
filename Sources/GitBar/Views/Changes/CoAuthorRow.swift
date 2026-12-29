import GitCore
import SwiftUI

struct CoAuthorRow: View {
    @EnvironmentObject var store: Store
    let author: CoAuthor

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "person.fill").foregroundStyle(.secondary)
            Text(author.name)
                .lineLimit(1)
                .help(author.email)
            Spacer(minLength: 4)
            Button {
                store.coAuthors.removeAll { $0.id == author.id }
            } label: {
                Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Remove co-author")
            .accessibilityLabel("Remove \(author.name)")
        }
        .font(.caption)
    }
}
