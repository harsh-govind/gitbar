import GitCore
import SwiftUI

struct MergeSheet: View {
    @EnvironmentObject var store: Store
    @LocalState var mode: MergeMode
    @LocalState private var query = ""
    @LocalState var picked: Branch?
    @LocalState private var preview: MergePreview?

    init(mode: MergeMode, picked: Branch?) {
        _mode = LocalState(initialValue: mode)
        _picked = LocalState(initialValue: picked)
    }

    private var list: [Branch] {
        store.branches.filter {
            !$0.isHead && (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query))
        }
        .sorted {
            ($0.name == store.defaultBranch ? 0 : 1) < ($1.name == store.defaultBranch ? 0 : 1)
        }
    }
    var body: some View {
        SheetBody(
            title: mode == .rebase
                ? "Rebase \(store.branchLabel) onto…" : "Merge into \(store.branchLabel)"
        ) {
            Picker("", selection: $mode) {
                Text("Merge").tag(MergeMode.merge)
                Text("Squash").tag(MergeMode.squash)
                Text("Rebase").tag(MergeMode.rebase)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            SearchField(prompt: "Find a branch", text: $query, autofocus: true)
            BranchPicker(branches: list, picked: $picked)
            MergeStatus(mode: mode, branch: picked, preview: preview).font(.callout).frame(
                minHeight: 34,
                alignment: .topLeading
            )
        } actions: {
            Button(mode.rawValue) { if let p = picked { store.integrate(p, mode) } }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(picked == nil || (preview?.commits == 0))
        }
        .task(id: picked) {
            preview = nil
            guard let p = picked else { return }
            let r = try? await store.git.previewMerge(p.name)
            if !Task.isCancelled { preview = r }
        }
    }
}
