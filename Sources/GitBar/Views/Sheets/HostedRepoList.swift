import GitCore
import SwiftUI

struct HostedRepoList: View {
    let repos: [HostedRepo]
    @Binding var picked: String

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 1) {
                ForEach(repos) { repo in
                    Row(
                        selected: picked == repo.nameWithOwner,
                        action: { picked = repo.nameWithOwner }
                    ) {
                        HStack {
                            Text(repo.nameWithOwner).lineLimit(1)
                            Spacer()
                            if repo.isPrivate {
                                Image(systemName: "lock")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .accessibilityLabel("Private")
                            }
                        }
                    }
                }
            }
        }
        .frame(height: 150)
    }
}
