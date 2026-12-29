import GitCore
import SwiftUI

struct CommitRow: View {
    @EnvironmentObject var store: Store
    let commit: Commit

    private var caption: String {
        "\(commit.author) · \(commit.date.formatted(.relative(presentation: .named)))"
    }

    var body: some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                Text(commit.subject.isEmpty ? "(no message)" : commit.subject).lineLimit(1)
                Text(caption)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 2)
            if let tag = commit.tags.first { TagLabel(text: tag) }
            if store.historyRef == nil, store.unpushed.contains(commit.sha) {
                Image(systemName: "arrow.up")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .help("Not pushed yet")
                    .accessibilityLabel("Not pushed")
            }
        }
        .padding(.vertical, 4)
    }
}
