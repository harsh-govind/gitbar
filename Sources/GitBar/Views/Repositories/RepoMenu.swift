import SwiftUI

struct RepoMenu: View {
    @EnvironmentObject var store: Store
    let repo: Repo

    var body: some View {
        Button("Show in Finder") { store.reveal(in: repo) }
        Button("Copy path") { store.copy(repo.path) }
        Divider()
        Button("Remove from list") { store.remove(repo) }
    }
}
