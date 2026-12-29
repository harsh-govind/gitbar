import GitCore
import SwiftUI

struct CommitMenu: View {
    @EnvironmentObject var store: Store
    let commit: Commit

    var body: some View {
        let onCurrent = store.showsCurrentBranch
        if onCurrent {
            let tidy = store.tidyCommits
            if tidy.contains(commit) {
                Button("Edit message…") { store.sheet = .tidy(tidy, squash: []) }
                if commit != tidy.last {
                    Button("Squash into the commit below…") {
                        store.sheet = .tidy(tidy, squash: [commit.sha])
                    }
                }
            }
            if commit.sha == store.status.oid {
                Button("Amend…") { store.startAmend() }
                if store.unpushed.contains(commit.sha) {
                    Button("Undo commit") { store.undoCommit() }
                }
            } else {
                Button("Reset to this commit…") { store.askReset(commit) }
            }
            Button("Revert changes in this commit") { store.revert(commit) }
        } else {
            Button("Cherry-pick onto \(store.branchLabel)") { store.cherryPick([commit]) }
        }
        Divider()
        Button("New branch from here…") {
            store.sheet = .newBranch(from: commit.sha, label: commit.short)
        }
        Button("Check out this commit") {
            store.perform("Checking out \(commit.short)") {
                try await $0.checkoutCommit(commit.sha)
            }
        }
        Button("Create tag…") { store.sheet = .tag(commit) }
        ForEach(commit.tags, id: \.self) { t in
            Button("Delete tag \(t)") {
                store.perform("Deleting tag") { try await $0.deleteTag(t) }
            }
        }
        Divider()
        Button("Copy SHA") { store.copy(commit.sha) }
        if store.isGitHub { Button("View on GitHub") { store.openWeb("/commit/\(commit.sha)") } }
    }
}
