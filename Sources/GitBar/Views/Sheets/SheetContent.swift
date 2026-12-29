import SwiftUI

struct SheetContent: View {
    @EnvironmentObject var store: Store
    let sheet: Sheet

    var body: some View {
        switch sheet {
        case .newBranch(let from, let label): NewBranchSheet(from: from, label: label)
        case .rename(let b):
            NameSheet(
                title: "Rename \(b.name)",
                field: "New name",
                button: "Rename",
                initial: b.name
            ) { n in
                store.perform("Renaming") { try await $0.renameBranch(b.name, to: n) }
            }
        case .tag(let c):
            NameSheet(
                title: "Create tag",
                field: "Tag name",
                button: "Create tag",
                note: "Tags \(c.short), and goes to the remote with your next push."
            ) { n in
                store.perform("Tagging") { try await $0.tag(n, at: c.sha) }
            }
        case .tidy(let c, let squash): TidySheet(commits: c, squash: squash)
        case .deleteBranch(let b): DeleteBranchSheet(branch: b)
        case .switching(let b): SwitchSheet(branch: b)
        case .merge(let mode, let branch): MergeSheet(mode: mode, picked: branch)
        case .coAuthor: CoAuthorSheet()
        case .clone: CloneSheet()
        case .create(let p): CreateSheet(path: p)
        case .publishRepo: PublishSheet()
        case .repoSettings: SettingsSheet()
        case .appSettings: AppSettingsSheet()
        case .confirm(let confirm): ConfirmSheet(confirm: confirm)
        }
    }
}
