import SwiftUI

struct AllReposRow: View {
    @EnvironmentObject var store: Store

    var body: some View {
        Row(selected: store.overview, action: { store.openOverview() }) {
            HStack {
                Label("All repositories", systemImage: "square.stack")
                Spacer()
                if !store.waiting.isEmpty {
                    Text("\(store.waiting.count) waiting")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
