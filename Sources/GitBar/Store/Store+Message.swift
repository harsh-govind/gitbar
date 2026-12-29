import GitCore

extension Store {
    var message: CommitMessage {
        get { CommitMessage(summary: summary, details: details, coAuthors: coAuthors) }
        set {
            summary = newValue.summary
            details = newValue.details
            coAuthors = newValue.coAuthors
        }
    }

    func addCoAuthor(_ author: CoAuthor) {
        guard !coAuthors.contains(where: { $0.id == author.id }) else { return }
        coAuthors.append(author)
    }

    func loadContributors() {
        let repo = repo
        let git = git
        Task {
            let people = await git.contributors(limit: Limits.contributors)
            if self.repo == repo { contributors = people }
        }
    }
}
