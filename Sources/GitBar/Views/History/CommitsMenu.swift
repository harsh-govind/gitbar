import GitCore
import SwiftUI

struct CommitsMenu: View {
    @EnvironmentObject var store: Store
    let commits: [Commit]

    var body: some View {
        if store.canSquash(commits) {
            Button("Squash \(commits.count) commits…") {
                store.sheet = .tidy(store.tidyCommits, squash: Set(commits.dropLast().map(\.sha)))
            }
        }
        if !store.showsCurrentBranch {
            Button("Cherry-pick \(commits.count) commits onto \(store.branchLabel)") {
                store.cherryPick(commits)
            }
        }
        Button("Copy \(commits.count) SHAs") {
            store.copy(commits.map(\.sha).joined(separator: "\n"))
        }
    }
}
