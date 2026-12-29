import GitCore
import SwiftUI

struct ChangeMenu: View {
    @EnvironmentObject var store: Store
    let files: [FileChange]

    var body: some View {
        if !files.isEmpty {
            Button(discardTitle, role: .destructive) { store.askDiscard(files) }
        }
        if files.count == 1, let file = files.first {
            Divider()
            ignoreButtons(file)
            Divider()
            if file.kind != .deleted {
                if let editor = store.editor {
                    Button("Open in \(editor.name)") { store.openInEditor(file.path) }
                }
                Button("Show in Finder") { store.reveal(file.path) }
            }
            Button("Copy path") { store.copy(file.path) }
        }
    }

    private var discardTitle: String {
        files.count == 1 ? "Discard changes…" : "Discard \(files.count) files…"
    }

    @ViewBuilder private func ignoreButtons(_ file: FileChange) -> some View {
        let type = (file.path as NSString).pathExtension
        Button("Ignore file") { store.ignore("/" + file.path) }
        if !file.dir.isEmpty {
            Button("Ignore folder \(file.dir)") { store.ignore("/" + file.dir + "/") }
        }
        if !type.isEmpty {
            Button("Ignore all .\(type) files") { store.ignore("*." + type) }
        }
    }
}
