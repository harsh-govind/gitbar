import SwiftUI

struct BranchList: View {
    @EnvironmentObject var store: Store
    @LocalState private var query = ""

    var body: some View {
        let groups = BranchGroups(store, matching: query)
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                SearchField(prompt: "Find a branch", text: $query, autofocus: true)
                    .onSubmit { if let first = groups.first { store.switchTo(first) } }
                Button("New") { store.sheet = .newBranch(from: nil, label: store.branchLabel) }
            }
            .padding(10)
            Divider()
            ScrollView {
                LazyVStack(spacing: 1) {
                    BranchSection(title: "Default branch", branches: groups.main)
                    BranchSection(title: "Recent", branches: groups.recent)
                    BranchSection(title: otherTitle(groups), branches: groups.others)
                    BranchSection(title: "On the remote", branches: groups.remotes)
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 8)
                if groups.isEmpty { NoBranches(query: query) }
            }
            Divider()
            mergeButton
        }
    }

    private var mergeButton: some View {
        Button {
            store.sheet = .merge(.merge)
        } label: {
            Label("Merge into \(store.branchLabel)…", systemImage: "arrow.triangle.merge")
                .lineLimit(1)
                .frame(maxWidth: .infinity)
        }
        .controlSize(.large)
        .padding(10)
        .disabled(store.operation != nil || store.status.oid == nil)
    }

    private func otherTitle(_ groups: BranchGroups) -> String {
        groups.main.isEmpty && groups.recent.isEmpty ? "Branches" : "Other branches"
    }
}
