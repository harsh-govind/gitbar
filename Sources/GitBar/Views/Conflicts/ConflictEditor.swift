import GitCore
import SwiftUI

struct ConflictEditor: View {
    @EnvironmentObject var store: Store
    let file: FileChange
    let conflict: ConflictFile

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(conflict.parts.enumerated()), id: \.offset) { index, part in
                        switch part {
                        case .text(let text):
                            ConflictContext(
                                text: text,
                                isFirst: index == 0,
                                isLast: index == conflict.parts.count - 1
                            )
                        case .block(let block): ConflictBlockView(block: block)
                        }
                    }
                }
                .padding(.vertical, 10)
            }
            Divider()
            footer
        }
    }

    private var footer: some View {
        let chosen = store.conflictChoices.count
        let total = conflict.blocks.count
        return HStack {
            Text("\(chosen) of \(total) \(total == 1 ? "conflict" : "conflicts") chosen")
                .foregroundStyle(.secondary)
            Spacer()
            Button(chosen == total ? "Save and mark resolved" : "Save") { store.saveConflict(file) }
                .buttonStyle(.borderedProminent)
                .disabled(chosen == 0 || store.busy != nil)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}
