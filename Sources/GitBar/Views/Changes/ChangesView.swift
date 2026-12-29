import GitCore
import SwiftUI

struct ChangesView: View {
    @EnvironmentObject var store: Store
    @LocalState private var query = ""

    private var files: [FileChange] {
        store.status.files.filter {
            query.isEmpty || $0.path.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if !store.status.files.isEmpty {
                filter
                Divider()
            }
            ChangeList(files: files)
            if !store.stashes.isEmpty {
                Divider()
                StashRow()
            }
            Divider()
            if store.operation != nil { OperationBox() } else { CommitBox() }
        }
    }

    private var filter: some View {
        HStack(spacing: 8) {
            if store.operation == nil {
                CheckBox(state: store.allCheck, label: "Include all files") { store.toggleAll() }
            }
            SearchField(prompt: "Filter files", text: $query)
        }
        .padding(.leading, store.operation == nil ? 8 : 12)
        .padding(.trailing, 12)
        .padding(.vertical, 8)
    }
}
