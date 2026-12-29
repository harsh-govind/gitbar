import SwiftUI

struct ChangesDetail: View {
    @EnvironmentObject var store: Store
    var body: some View {
        if store.status.files.isEmpty {
            AllClear()
        } else if store.selection.count > 1 {
            Empty(
                icon: "doc.on.doc",
                title: "\(store.selection.count) files selected",
                text:
                    "Right-click to discard them, or use a checkbox to include or leave out all of them."
            )
        } else if let f = store.diffFile, let d = store.diff {
            VStack(spacing: 0) {
                DiffHeader(file: f, diff: d)
                if f.kind == .conflicted { ConflictBar(file: f) }
                if f.kind == .conflicted, let conflict = store.conflictFile {
                    ConflictEditor(file: f, conflict: conflict).id(f.path)
                } else {
                    DiffBody(file: f, diff: d, commit: nil).id(f.path)
                }
            }
        } else {
            Color.clear
        }
    }
}
