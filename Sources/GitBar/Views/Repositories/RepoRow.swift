import SwiftUI

struct RepoRow: View {
    @EnvironmentObject var store: Store
    let repo: Repo

    var body: some View {
        let badge = store.badges[repo.path] ?? RepoBadge()
        let exists = repo.exists
        Row(
            selected: repo == store.repo && !store.overview,
            action: { store.select(repo) }
        ) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(repo.name).lineLimit(1)
                    Text(exists ? repo.folder : "Folder not found")
                        .font(.caption)
                        .foregroundStyle(
                            exists ? AnyShapeStyle(.secondary) : AnyShapeStyle(.orange)
                        )
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer(minLength: 4)
                AheadBehind(ahead: badge.ahead, behind: badge.behind)
                if badge.changes > 0 {
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 7, height: 7)
                        .help("\(badge.changes) changed files")
                        .accessibilityLabel("\(badge.changes) changed files")
                }
            }
        }
        .contextMenu { RepoMenu(repo: repo) }
    }
}
