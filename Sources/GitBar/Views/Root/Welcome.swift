import SwiftUI

struct Welcome: View {
    @EnvironmentObject var store: Store
    var body: some View {
        VStack(spacing: 16) {
            Empty(
                icon: "folder.badge.plus",
                title: "Add your first repository",
                text:
                    "Pick a repository, or a folder full of them. You can also drop a folder here."
            ).fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Add folder…") { store.chooseFolder() }.buttonStyle(.borderedProminent)
                Button("Clone…") { store.sheet = .clone }
            }.controlSize(.large)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
