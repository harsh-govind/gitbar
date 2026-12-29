import SwiftUI

struct AddRepoMenu: View {
    @EnvironmentObject var store: Store

    var body: some View {
        Menu {
            Button("Add folder…") { store.chooseFolder() }
            Button("Clone repository…") { store.sheet = .clone }
            Button("Create new repository…", action: create)
        } label: {
            Label("Add", systemImage: "plus")
        }
        .fixedSize()
    }

    private func create() {
        let message = "Choose or create the folder for the new repository."
        if let folder = store.pick("Create here", message: message)?.first {
            store.sheet = .create(folder.path)
        }
    }
}
