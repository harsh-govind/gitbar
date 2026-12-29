public struct CommitSpan: Equatable, Sendable {
    public let oldest: Commit
    public let newest: Commit

    public var id: String { oldest.sha + ".." + newest.sha }

    public init(_ commit: Commit) {
        oldest = commit
        newest = commit
    }

    public init?(newestFirst commits: [Commit]) {
        guard let newest = commits.first, let oldest = commits.last,
            zip(commits, commits.dropFirst()).allSatisfy({ $0.parents.first == $1.sha })
        else { return nil }
        self.newest = newest
        self.oldest = oldest
    }
}
