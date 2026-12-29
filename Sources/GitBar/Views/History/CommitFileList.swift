import SwiftUI

struct CommitFileList: View {
    @EnvironmentObject var store: Store

    var body: some View {
        List(selection: $store.commitFile) {
            ForEach(store.commitFiles) { file in
                HStack(spacing: 6) {
                    PathLabel(file: file)
                    Spacer(minLength: 4)
                    KindIcon(kind: file.kind)
                }
                .tag(file.path)
                .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 26)
        .frame(width: 190)
        .contextMenu(forSelectionType: String.self) { paths in
            if let path = paths.first {
                if let editor = store.editor {
                    Button("Open in \(editor.name)") { store.openInEditor(path) }
                }
                Button("Copy path") { store.copy(path) }
            }
        }
    }
}
