import SwiftUI

struct RepoFoldout: View {
    @EnvironmentObject var store: Store
    @LocalState private var query = ""

    private var shown: [Repo] {
        store.repos.filter { query.isEmpty || $0.path.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                SearchField(prompt: "Find a repository", text: $query, autofocus: true)
                    .onSubmit { if let first = shown.first { store.select(first) } }
                AddRepoMenu()
            }
            .padding(10)
            Divider()
            if shown.isEmpty {
                Empty(
                    icon: "folder",
                    title: query.isEmpty ? "No repositories yet" : "No matches",
                    text: ""
                )
            }
            ScrollView {
                LazyVStack(spacing: 1) {
                    if query.isEmpty, store.repos.count > 1 { AllReposRow().padding(.bottom, 4) }
                    ForEach(shown) { RepoRow(repo: $0) }
                }
                .padding(8)
            }
        }
        .onAppear { store.loadBadges() }
    }
}
