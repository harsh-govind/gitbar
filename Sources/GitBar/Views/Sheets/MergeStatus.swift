import GitCore
import SwiftUI

struct MergeStatus: View {
    @EnvironmentObject var store: Store
    let mode: MergeMode
    let branch: Branch?
    let preview: MergePreview?

    var body: some View {
        if let branch, let preview {
            result(branch, preview)
        } else {
            Text(branch == nil ? "Choose a branch." : "Checking…").foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private func result(_ branch: Branch, _ preview: MergePreview) -> some View {
        let commits = "\(preview.commits) \(preview.commits == 1 ? "commit" : "commits")"
        let files = "\(preview.conflicts.count) \(preview.conflicts.count == 1 ? "file" : "files")"
        if preview.commits == 0 {
            Text("\(store.branchLabel) already has everything from \(branch.name).")
                .foregroundStyle(.secondary)
        } else if mode == .rebase {
            Text(
                """
                Your commits are replayed on top of \(commits). \
                Pushed branches need a force push afterwards.
                """
            )
            .foregroundStyle(.secondary)
        } else if preview.conflicts.isEmpty {
            Label(
                "\(commits) \(preview.commits == 1 ? "merges" : "merge") cleanly.",
                systemImage: "checkmark.circle"
            )
            .foregroundStyle(.green)
        } else {
            Label(
                "Conflicts in \(files), which you'll resolve next.",
                systemImage: "exclamationmark.triangle"
            )
            .foregroundStyle(.orange)
            .help(preview.conflicts.joined(separator: "\n"))
        }
    }
}
