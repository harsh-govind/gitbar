import GitCore
import SwiftUI

struct ConflictBar: View {
    @EnvironmentObject var store: Store
    let file: FileChange
    var body: some View {
        let rebase = store.operation == .rebase
        HStack(spacing: 8) {
            if let e = store.editor {
                Button("Open in \(e.name)") { store.openInEditor(file.path) }
            }
            Button(rebase ? "Use target branch" : "Use current") { resolve(.ours) }
            Button(rebase ? "Use my commit" : "Use incoming") { resolve(.theirs) }
            Spacer()
            Button("Mark resolved") {
                if store.git.hasMarkers(file.path) {
                    store.error = "\(file.name) still has conflict markers."
                } else {
                    store.perform("Resolving") { try await $0.markResolved([file.path]) }
                }
            }
        }
        .disabled(store.busy != nil)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.1))
        .overlay(alignment: .bottom) { Divider() }
    }
    private func resolve(_ s: Side) {
        let f = file
        store.perform("Resolving") { try await $0.resolve(f, using: s) }
    }
}
