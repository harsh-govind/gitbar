import GitCore
import SwiftUI

struct CoAuthorBar: View {
    @EnvironmentObject var store: Store

    private var available: [CoAuthor] {
        store.contributors.filter { person in !store.coAuthors.contains { $0.id == person.id } }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(store.coAuthors) { CoAuthorRow(author: $0) }
            Menu {
                ForEach(available) { person in
                    Button("\(person.name) (\(person.email))") { store.addCoAuthor(person) }
                }
                if !available.isEmpty { Divider() }
                Button("Someone else…") { store.sheet = .coAuthor }
            } label: {
                Label("Add co-author", systemImage: "person.badge.plus")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .contentShape(Rectangle())
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .fixedSize()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task(id: store.repo) { store.loadContributors() }
    }
}
