import GitCore

extension Store {
    var selectedCommits: [Commit] { commits.filter { commitIDs.contains($0.sha) } }
    var commitSpan: CommitSpan? { CommitSpan(newestFirst: selectedCommits) }

    func selectCommit(_ sha: String?) { commitIDs = sha.map { [$0] } ?? [] }

    func canSquash(_ picked: [Commit]) -> Bool {
        let tidy = Set(tidyCommits)
        return picked.count > 1 && picked.allSatisfy(tidy.contains)
            && CommitSpan(newestFirst: picked) != nil
    }

    func loadCommit() {
        commitFiles = []
        commitFile = nil
        guard let span = commitSpan else {
            loadDiff()
            return
        }
        let git = git
        Task {
            let files = (try? await git.files(in: span)) ?? []
            guard commitSpan == span else { return }
            commitFiles = files
            commitFile = files.first?.path
        }
    }
}
