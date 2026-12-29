public struct CheckWatch: Sendable {
    private var running: [String: Set<Int>] = [:]
    public init() {}
    public var repositories: [String] { Array(running.keys) }

    public mutating func update(_ repo: String, _ list: [PullRequest], author: String)
        -> [PullRequest]
    {
        let mine = list.filter { $0.author.login == author }
        let before = running[repo] ?? []
        let now = Set(mine.filter { $0.checks.running > 0 }.map(\.number))
        running[repo] = now.isEmpty ? nil : now
        return mine.filter {
            before.contains($0.number) && !now.contains($0.number) && $0.checks.state != .none
        }
    }
}
