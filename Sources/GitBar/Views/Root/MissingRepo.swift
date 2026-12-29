import SwiftUI

struct MissingRepo: View {
    @EnvironmentObject var store: Store
    let message: String

    var body: some View {
        VStack(spacing: 14) {
            Empty(
                icon: "folder.badge.questionmark",
                title: "Can't open \(store.repo?.name ?? "")",
                text: message
            )
            .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Try again") { store.refresh() }
                Button("Remove from list") {
                    if let repo = store.repo { store.remove(repo) }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
