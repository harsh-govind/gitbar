import SwiftUI

struct CommitBox: View {
    @EnvironmentObject var store: Store

    var body: some View {
        VStack(spacing: 8) {
            if store.amending { AmendBar() }
            SummaryField()
            DescriptionField()
            CoAuthorBar()
            Button {
                store.commitChanges()
            } label: {
                Text(label)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut(.return, modifiers: .command)
            .disabled(!store.canCommit)
            .help("⌘Return")
            if !store.amending { LastCommitBar() }
        }
        .padding(12)
    }

    private var label: String {
        if !store.conflicts.isEmpty { return "Resolve conflicts to commit" }
        if store.amending { return "Amend last commit" }
        let count = store.commitCount
        if count == 0 { return "Commit to \(store.branchLabel)" }
        return "Commit \(count) \(count == 1 ? "file" : "files") to \(store.branchLabel)"
    }
}
