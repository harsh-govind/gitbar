import SwiftUI

struct OverviewView: View {
    @EnvironmentObject var store: Store
    @LocalState private var query = ""

    private var shown: [Repo] {
        query.isEmpty
            ? store.repos : store.repos.filter { $0.path.localizedCaseInsensitiveContains(query) }
    }
    private func needsAttention(_ r: Repo) -> Bool {
        guard r.exists else { return true }
        return store.repoErrors[r.path] != nil
            || store.badges[r.path].map { $0.isWaiting || $0.behind > 0 } == true
    }

    var body: some View {
        let attention = shown.filter(needsAttention)
        let rest = shown.filter { !needsAttention($0) }
        let behind = store.repos.filter(store.canFastForward).count
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                SearchField(prompt: "Find a repository", text: $query).frame(maxWidth: 260)
                Spacer()
                if store.overviewBusy { ProgressView().controlSize(.small) }
                Button("Fetch all") { store.fetchAll() }
                Button(behind > 0 ? "Pull \(behind)" : "Pull all") { store.pullAll() }
                    .disabled(behind == 0)
                    .help(
                        "Updates repositories that are behind and have no commits of their own to combine"
                    )
            }
            .disabled(store.overviewBusy || store.busy != nil)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            Divider()
            ScrollView {
                LazyVStack(spacing: 1) {
                    if attention.isEmpty && !rest.isEmpty && query.isEmpty {
                        Label(
                            "Everything is committed, pushed and up to date.",
                            systemImage: "checkmark.circle"
                        )
                        .foregroundStyle(.secondary)
                        .padding(20)
                    }
                    if !attention.isEmpty {
                        SectionTitle("Needs attention")
                        ForEach(attention) { OverviewRow(repo: $0) }
                    }
                    if !rest.isEmpty {
                        SectionTitle("Up to date")
                        ForEach(rest) { OverviewRow(repo: $0) }
                    }
                    if shown.isEmpty {
                        Text("No matches")
                            .foregroundStyle(.secondary)
                            .padding(30)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 12)
            }
        }
    }
}
