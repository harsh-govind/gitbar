import SwiftUI

struct NewBranchSheet: View {
    @EnvironmentObject var store: Store
    let from: String?, label: String
    @LocalState private var name = ""
    @LocalState private var useDefault = false
    private var clean: String {
        name.branchName
    }
    var body: some View {
        SheetBody(title: "New branch") {
            Field(label: "Name", text: $name, focus: true)
            if from == nil, let d = store.defaultBranch, d != store.status.branch {
                Picker("Based on", selection: $useDefault) {
                    Text(label).tag(false)
                    Text(d).tag(true)
                }.pickerStyle(.radioGroup)
            } else {
                Text("Based on \(label)")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            if !store.status.files.isEmpty {
                Text("Your uncommitted changes come with you.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        } actions: {
            Button("Create branch") {
                let d = store.defaultBranch
                let base =
                    useDefault
                    ? (store.branches.first { !$0.isRemote && $0.name == d }
                        ?? store.branches.first { $0.shortName == d })?.name : from
                store.createBranch(clean, from: base)
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
            .disabled(clean.isEmpty)
        }
    }
}
