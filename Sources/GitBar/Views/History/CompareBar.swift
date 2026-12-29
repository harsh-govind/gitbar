import GitCore
import SwiftUI

struct CompareBar: View {
    @EnvironmentObject var store: Store
    let branch: Branch

    private var scope: Binding<HistoryScope> {
        Binding(get: { store.historyScope }, set: { store.showScope($0) })
    }

    var body: some View {
        VStack(spacing: 8) {
            Picker("Commits", selection: scope) {
                Text(title("Behind", store.comparison?.behind)).tag(HistoryScope.behind)
                Text(title("Ahead", store.comparison?.ahead)).tag(HistoryScope.ahead)
                Text("All").tag(HistoryScope.all)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            Text(explanation)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            if store.historyScope == .behind, let behind = store.comparison?.behind, behind > 0 {
                Button {
                    store.sheet = .merge(.merge, from: branch)
                } label: {
                    Text("Merge into \(store.branchLabel)…")
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .frame(maxWidth: .infinity)
                }
                .disabled(store.busy != nil || store.operation != nil)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        Divider()
    }

    private var explanation: String {
        switch store.historyScope {
        case .behind: "On \(branch.name), but not on \(store.branchLabel)."
        case .ahead: "On \(store.branchLabel), but not on \(branch.name)."
        case .all: "Everything on \(branch.name)."
        }
    }

    private func title(_ name: String, _ count: Int?) -> String {
        count.map { "\(name) \($0)" } ?? name
    }
}
