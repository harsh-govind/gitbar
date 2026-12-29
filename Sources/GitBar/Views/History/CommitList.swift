import SwiftUI

struct CommitList: View {
    @EnvironmentObject var store: Store

    var body: some View {
        List(selection: $store.commitIDs) {
            ForEach(store.commits) { commit in
                CommitRow(commit: commit)
                    .tag(commit.sha)
                    .listRowSeparator(.hidden)
                    .onAppear {
                        if commit.sha == store.commits.last?.sha { store.loadMoreHistory() }
                    }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .contextMenu(forSelectionType: String.self) { ids in
            let picked = store.commits.filter { ids.contains($0.sha) }
            if picked.count == 1 {
                CommitMenu(commit: picked[0])
            } else if !picked.isEmpty {
                CommitsMenu(commits: picked)
            }
        }
        .overlay {
            if store.commits.isEmpty {
                Text(store.historyRef == nil ? "No commits yet" : "No commits here")
                    .foregroundStyle(.secondary)
            }
        }
    }
}
