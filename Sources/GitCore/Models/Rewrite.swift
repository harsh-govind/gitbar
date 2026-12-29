public struct RewriteGroup: Equatable, Sendable {
    public var commits: [String]
    public var message: String?
    public init(commits: [String], message: String? = nil) {
        self.commits = commits
        self.message = message
    }
}

public struct RewriteResult: Sendable {
    public var outcome: Outcome
    public var before: String, after: String
    public var canUndo: Bool
}
