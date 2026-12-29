import SwiftUI

struct PullRequestList: View {
    @EnvironmentObject var store: Store

    var body: some View {
        Group {
            if let error = store.pullRequestError {
                Empty(
                    icon: "exclamationmark.triangle",
                    title: "Couldn't load pull requests",
                    text: error
                )
            } else if let list = store.pullRequests, list.isEmpty {
                Empty(icon: "arrow.triangle.pull", title: "No open pull requests", text: "")
            } else if let list = store.pullRequests {
                ScrollView {
                    LazyVStack(spacing: 1) {
                        ForEach(list) { PullRequestRow(pullRequest: $0) }
                    }
                    .padding(8)
                }
            } else {
                LoadingView()
            }
        }
        .onAppear { store.loadPullRequests() }
        Divider()
        Button("Create pull request") { store.createPullRequest() }
            .controlSize(.large)
            .padding(10)
            .disabled(store.status.branch == nil)
    }
}
