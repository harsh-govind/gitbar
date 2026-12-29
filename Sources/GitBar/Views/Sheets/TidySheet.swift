import GitCore
import SwiftUI

struct TidySheet: View {
    @EnvironmentObject var store: Store
    let commits: [Commit]
    let squash: Set<String>
    @LocalState private var items: [TidyItem] = []

    var body: some View {
        SheetBody(
            title: "Tidy up commits",
            message: """
                These commits are only on this Mac. Drag to reorder, edit a message, or squash \
                a commit into the one below it.
                """
        ) {
            list
            Text(result)
                .font(.callout)
                .foregroundStyle(.secondary)
        } actions: {
            Button("Apply") {
                store.tidy(onto: commits.last?.parents.first, TidyItem.groups(items))
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
            .disabled(!isChanged || hasBlank)
        }
        .onAppear {
            items = commits.map {
                TidyItem(commit: $0, subject: $0.subject, squash: squash.contains($0.sha))
            }
            settle()
        }
    }

    private var list: some View {
        List {
            ForEach($items) { $item in
                let index = items.firstIndex(of: item) ?? 0
                TidyRow(
                    item: $item,
                    isFirst: index == 0,
                    isLast: index == items.count - 1,
                    move: { move(index, by: $0) }
                )
            }
            .onMove {
                items.move(fromOffsets: $0, toOffset: $1)
                settle()
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .frame(height: min(320, CGFloat(max(2, items.count)) * 42 + 8))
        .background(
            .primary.opacity(0.04),
            in: RoundedRectangle(cornerRadius: Layout.listRadius)
        )
    }

    private var isChanged: Bool {
        items.map(\.id) != commits.map(\.sha) || items.contains(where: \.isEdited)
    }

    private var hasBlank: Bool { items.contains { !$0.squash && $0.trimmed.isEmpty } }

    private var result: String {
        guard isChanged else { return "Newest first." }
        let verb = commits.count == 1 ? "commit becomes" : "commits become"
        let count = TidyItem.groups(items).count
        return "\(commits.count) \(verb) \(count). Your files stay the same."
    }

    private func move(_ index: Int, by offset: Int) {
        guard items.indices.contains(index), items.indices.contains(index + offset) else { return }
        items.swapAt(index, index + offset)
        settle()
    }

    private func settle() {
        if let last = items.indices.last { items[last].squash = false }
    }
}
