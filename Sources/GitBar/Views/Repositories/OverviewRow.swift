import SwiftUI

struct OverviewRow: View {
    @EnvironmentObject var store: Store
    let repo: Repo

    var body: some View {
        let b = store.badges[repo.path] ?? RepoBadge()
        HStack(spacing: 4) {
            Row(action: { store.select(repo) }) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            Text(repo.name)
                                .fontWeight(.medium)
                                .lineLimit(1)
                            if let n = b.branch {
                                Label(n, systemImage: "arrow.triangle.branch")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        if let e = store.repoErrors[repo.path] {
                            Text(e)
                                .font(.caption)
                                .foregroundStyle(.orange)
                                .lineLimit(2)
                                .help(e)
                        } else if !repo.exists {
                            Text("Folder not found")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                    }
                    Spacer(minLength: 8)
                    if let a = store.repoActivity[repo.path] {
                        Text(a + "…")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    } else {
                        Text(summary(b))
                            .font(.callout.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }
            if store.canFastForward(repo) {
                Button("Pull") { store.pull([repo]) }
                    .disabled(store.overviewBusy || store.busy != nil)
                    .padding(.trailing, 6)
            }
        }
        .contextMenu { RepoMenu(repo: repo) }
    }

    private func summary(_ b: RepoBadge) -> String {
        [
            b.conflicts > 0 ? "\(b.conflicts) in conflict" : nil,
            b.changes > 0 ? "\(b.changes) changed" : nil,
            b.ahead > 0 ? "\(b.ahead) to push" : nil,
            b.behind > 0 ? "\(b.behind) to pull" : nil,
        ].compactMap { $0 }.joined(separator: " · ")
    }
}
