import GitCore
import SwiftUI

struct DeleteBranchSheet: View {
    @EnvironmentObject var store: Store
    let branch: Branch
    @LocalState private var remote = false
    @LocalState private var merged = true
    var body: some View {
        SheetBody(
            title: "Delete \(branch.name)?",
            message: branch.isRemote
                ? "This deletes the branch on \(branch.remote ?? "the remote") for everyone." : nil
        ) {
            if !merged {
                Label(
                    "It has commits that aren't in \(store.branchLabel).",
                    systemImage: "exclamationmark.triangle"
                ).foregroundStyle(.orange)
            }
            if let u = branch.upstream, !branch.isRemote,
                store.branches.contains(where: { $0.isRemote && $0.name == u })
            {
                Toggle("Also delete \(u)", isOn: $remote)
            }
        } actions: {
            Button("Delete", role: .destructive) {
                let r = remote
                store.perform("Deleting \(branch.name)") {
                    try await $0.deleteBranch(branch, alsoRemote: r)
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
        }.task { merged = await store.git.isMerged(branch.name) }
    }
}
