import SwiftUI

struct AllClear: View {
    @EnvironmentObject var store: Store
    private var next: (String, String)? {
        switch store.sync {
        case .publishRepo: ("This repository is only on this Mac.", "Publish repository")
        case .publishBranch: ("This branch hasn't been published yet.", "Publish branch")
        case .pull: ("\(store.status.behind) new on \(store.remote ?? "the remote").", "Pull")
        case .push: ("\(store.status.ahead) to push to \(store.remote ?? "the remote").", "Push")
        case .fetch: nil
        }
    }
    var body: some View {
        VStack(spacing: 14) {
            Empty(
                icon: "checkmark.circle",
                title: "No local changes",
                text: next?.0 ?? "Everything is committed and up to date."
            ).fixedSize(horizontal: false, vertical: true)
            HStack {
                if let n = next { Button(n.1) { store.runSync() }.buttonStyle(.borderedProminent) }
                if let e = store.editor { Button("Open in \(e.name)") { store.openInEditor() } }
                Button("Show in Finder") { store.reveal() }
            }.disabled(store.busy != nil)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
