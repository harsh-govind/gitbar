import SwiftUI

struct CommitList: View {
    @EnvironmentObject var store: Store

    var body: some View {
        List(selection: $store.commitID) {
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
            if let commit = store.commits.first(where: { ids.contains($0.sha) }) {
                CommitMenu(commit: commit)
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
