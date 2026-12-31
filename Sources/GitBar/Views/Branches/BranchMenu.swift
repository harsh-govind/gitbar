import GitCore
import SwiftUI

struct BranchMenu: View {
    @EnvironmentObject var store: Store
    let branch: Branch

    var body: some View {
        Button("New branch from here…") {
            store.sheet = .newBranch(from: branch.name, label: branch.name)
        }
        Button("View history") {
            store.foldout = nil
            store.tab = .history
            store.showHistory(of: branch.isHead ? nil : branch.ref, scope: .all)
        }
        if !branch.isHead {
            Button("Compare with current branch") {
                store.foldout = nil
                store.tab = .history
                store.showHistory(of: branch.ref)
            }
            Button("Merge into current branch") { store.integrate(branch, .merge) }
            Button("Rebase current branch onto this") { store.integrate(branch, .rebase) }
        }
        Divider()
        Button("Copy name") { store.copy(branch.name) }
        if store.isGitHub && (branch.isRemote || branch.upstream != nil) {
            Button("View on GitHub") {
                store.openWeb(
                    "/tree/"
                        + (branch.shortName.addingPercentEncoding(
                            withAllowedCharacters: .urlPathAllowed
                        )
                            ?? "")
                )
            }
        }
        Divider()
        if !branch.isRemote { Button("Rename…") { store.sheet = .rename(branch) } }
        Button("Delete…", role: .destructive) { store.sheet = .deleteBranch(branch) }.disabled(
            branch.isHead || branch.worktree != nil
        )
    }
}
