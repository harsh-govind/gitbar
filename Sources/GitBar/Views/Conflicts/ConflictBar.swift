import GitCore
import SwiftUI

struct ConflictBar: View {
    @EnvironmentObject var store: Store
    let file: FileChange

    var body: some View {
        HStack(spacing: 8) {
            if let editor = store.editor {
                Button("Open in \(editor.name)") { store.openInEditor(file.path) }
            }
            Menu("Whole file") {
                Button("Use \(store.ourSideName.lowercased())") { resolve(.ours) }
                Button("Use \(store.theirSideName.lowercased())") { resolve(.theirs) }
            }
            .fixedSize()
            Spacer()
            if store.conflictFile == nil {
                Button("Mark resolved", action: markResolved)
            }
        }
        .disabled(store.busy != nil)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.1))
        .overlay(alignment: .bottom) { Divider() }
    }

    private func markResolved() {
        guard !store.git.hasMarkers(file.path) else {
            store.error = "\(file.name) still has conflict markers."
            return
        }
        store.perform("Resolving") { try await $0.markResolved([file.path]) }
    }

    private func resolve(_ side: Side) {
        store.perform("Resolving") { try await $0.resolve(file, using: side) }
    }
}
