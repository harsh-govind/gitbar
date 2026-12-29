import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: Store

    private var ref: Binding<String> {
        Binding(
            get: { store.historyRef ?? "" },
            set: { store.showHistory(of: $0.isEmpty ? nil : $0) }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Branch", selection: ref) {
                Text("\(store.branchLabel) (current)").tag("")
                Divider()
                Section("Compare with") {
                    ForEach(store.branches.filter { !$0.isHead }) { Text($0.name).tag($0.ref) }
                }
            }
            .labelsHidden()
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            Divider()
            if let branch = store.comparedBranch { CompareBar(branch: branch) } else { TidyBar() }
            CommitList()
        }
    }
}
