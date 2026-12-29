import GitCore
import SwiftUI

struct ChangeList: View {
    @EnvironmentObject var store: Store
    let files: [FileChange]

    var body: some View {
        List(selection: $store.selection) {
            ForEach(files) { file in
                ChangeRow(file: file)
                    .tag(file.path)
                    .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 26)
        .contextMenu(forSelectionType: String.self) { paths in
            ChangeMenu(files: store.status.files.filter { paths.contains($0.path) })
        } primaryAction: { paths in
            if let path = paths.first { store.openInEditor(path) }
        }
        .overlay {
            if files.isEmpty {
                Text(store.status.files.isEmpty ? "No local changes" : "No matching files")
                    .foregroundStyle(.secondary)
            }
        }
    }
}
