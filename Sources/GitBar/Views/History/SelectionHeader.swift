import GitCore
import SwiftUI

struct SelectionHeader: View {
    @EnvironmentObject var store: Store
    let span: CommitSpan

    private var authors: String {
        let names = store.selectedCommits.map(\.author)
        return Set(names).sorted().joined(separator: ", ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(store.selectedCommits.count) commits together").font(.headline)
            HStack(spacing: 12) {
                Text("\(span.oldest.short) to \(span.newest.short)").monospaced()
                Text(authors).truncationMode(.tail)
                FileCount(count: store.commitFiles.count)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
    }
}
