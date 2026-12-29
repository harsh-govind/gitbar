import SwiftUI

struct NoBranches: View {
    @EnvironmentObject var store: Store
    let query: String

    var body: some View {
        VStack(spacing: 10) {
            Text(query.isEmpty ? "No branches yet" : "No branch called “\(query)”")
                .foregroundStyle(.secondary)
            if !query.isEmpty {
                Button("Create it") { store.createBranch(query.branchName, from: nil) }
            }
        }
        .padding(30)
    }
}
