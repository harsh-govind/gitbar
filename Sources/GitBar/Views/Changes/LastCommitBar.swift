import GitCore
import SwiftUI

struct LastCommitBar: View {
    @EnvironmentObject var store: Store

    private var commit: Commit? {
        guard store.historyRef == nil, let first = store.commits.first,
            first.sha == store.status.oid, store.unpushed.contains(first.sha)
        else { return nil }
        return first
    }

    var body: some View {
        if let commit {
            HStack(spacing: 6) {
                Text(commit.subject)
                    .lineLimit(1)
                    .foregroundStyle(.secondary)
                    .help("Last commit: \(commit.subject)")
                Spacer(minLength: 4)
                Button("Amend") { store.startAmend() }
                Button("Undo") { store.undoCommit() }
            }
            .font(.caption)
            .buttonStyle(.link)
            .disabled(store.busy != nil)
        }
    }
}
