import SwiftUI

struct MoreMenu: View {
    @EnvironmentObject var store: Store
    var body: some View {
        Menu {
            if store.repo != nil, !store.overview {
                if let e = store.editor { Button("Open in \(e.name)") { store.openInEditor() } }
                Button("Open in Terminal") { store.openTerminal() }
                Button("Show in Finder") { store.reveal() }
                if store.webURL != nil {
                    Button(store.isGitHub ? "View on GitHub" : "View in browser") {
                        store.openWeb()
                    }
                }
                Divider()
                Button("Merge into current branch…") { store.sheet = .merge(.merge) }
                Button("Squash and merge…") { store.sheet = .merge(.squash) }
                Button("Rebase current branch…") { store.sheet = .merge(.rebase) }
                if store.isGitHub {
                    Button("Create pull request") { store.createPullRequest() }.disabled(
                        store.status.branch == nil
                    )
                }
                Divider()
                Button("Stash all changes") { store.stashAll() }.disabled(
                    store.status.files.isEmpty
                )
                Button("Discard all changes…") { store.askDiscard(store.status.files) }.disabled(
                    store.status.files.isEmpty
                )
                Divider()
                Button("Repository settings…") { store.sheet = .repoSettings }
                Divider()
            }
            Button("GitBar settings…") { store.sheet = .appSettings }
            Divider()
            Button("Quit GitBar") { NSApp.terminate(nil) }
        } label: {
            Image(systemName: "ellipsis")
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel("More")
    }
}
