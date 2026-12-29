import GitCore
import SwiftUI

struct PullRequestRow: View {
    @EnvironmentObject var store: Store
    let pullRequest: PullRequest

    private var caption: String {
        let draft = pullRequest.isDraft ? " · Draft" : ""
        return "#\(pullRequest.number) by \(pullRequest.author.login)\(draft)"
    }

    var body: some View {
        Row(action: checkout) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(pullRequest.title).lineLimit(2)
                    Text(caption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                ChecksIcon(checks: pullRequest.checks)
            }
        }
        .contextMenu {
            if let url = URL(string: pullRequest.url) {
                Button("View on GitHub") { store.open(url) }
            }
            if pullRequest.checks.state != .none, let url = URL(string: pullRequest.url + "/checks")
            {
                Button("View checks") { store.open(url) }
            }
        }
    }

    private func checkout() {
        let number = pullRequest.number
        store.perform("Checking out #\(number)") { try await $0.checkoutPR(number) }
    }
}
