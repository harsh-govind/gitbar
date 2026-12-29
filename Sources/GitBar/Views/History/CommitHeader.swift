import GitCore
import SwiftUI

struct CommitHeader: View {
    @EnvironmentObject var store: Store
    let commit: Commit

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(commit.subject)
                .font(.headline)
                .textSelection(.enabled)
                .lineLimit(3)
            if !commit.body.isEmpty { message }
            facts
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
    }

    private var message: some View {
        ScrollView {
            Text(commit.body)
                .font(.callout)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxHeight: 80)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var facts: some View {
        HStack(spacing: 12) {
            Text(commit.author).help(commit.email)
            Text(commit.date.formatted(date: .abbreviated, time: .shortened))
            Button {
                store.copy(commit.sha)
            } label: {
                Label(commit.short, systemImage: "doc.on.doc").monospaced()
            }
            .buttonStyle(.plain)
            .help("Copy SHA")
            FileCount(count: store.commitFiles.count)
            ForEach(commit.tags, id: \.self) { TagLabel(text: $0) }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }
}
