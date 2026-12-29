import GitCore
import SwiftUI

struct SwitchSheet: View {
    @EnvironmentObject var store: Store
    let branch: Branch
    @LocalState private var stash = true
    var body: some View {
        SheetBody(
            title: "Switch to \(branch.shortName)",
            message: "You have uncommitted changes. What should happen to them?"
        ) {
            Picker("", selection: $stash) {
                Text("Stash them on \(store.branchLabel)").tag(true)
                Text("Bring them to \(branch.shortName)").tag(false)
            }
            .pickerStyle(.radioGroup)
            .labelsHidden()
        } actions: {
            Button("Switch branch") { store.checkout(branch, stashFirst: stash) }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
        }
    }
}
