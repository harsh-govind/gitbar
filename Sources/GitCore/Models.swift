import Foundation

public enum ChangeKind: String, Sendable { case added, modified, deleted, renamed, conflicted }

public struct FileChange: Identifiable, Hashable, Sendable {
    public var path: String
    public var oldPath: String?
    public var kind: ChangeKind
    public var untracked = false
    public var submodule = false
    /// Two-letter unmerged code (UU, DU, UD…) when `kind` is `.conflicted`.
    public var conflict = ""
    public var id: String { path }
    public var name: String { (path as NSString).lastPathComponent }
    public var dir: String { (path as NSString).deletingLastPathComponent }
    public init(path: String, oldPath: String? = nil, kind: ChangeKind, untracked: Bool = false) {
        self.path = path; self.oldPath = oldPath; self.kind = kind; self.untracked = untracked
    }
}

public struct Status: Equatable, Sendable {
    public var oid: String?            // nil before the first commit
    public var branch: String?         // nil when detached
    public var upstream: String?       // nil when unset or deleted on the remote
    public var ahead = 0
    public var behind = 0
    public var files: [FileChange] = []
    public init() {}
}

public enum GitOperation: String, Sendable {
    case merge, rebase, cherryPick = "cherry-pick", revert
    public var title: String {
        switch self {
        case .merge: "Merge"
        case .rebase: "Rebase"
        case .cherryPick: "Cherry-pick"
        case .revert: "Revert"
        }
    }
}

public struct Branch: Identifiable, Hashable, Sendable {
    public var ref: String
    public var name: String            // "main" or "origin/main"
    public var isRemote: Bool
    public var isHead: Bool
    public var upstream: String?
    public var upstreamRemote: String?
    public var upstreamRef: String?
    public var date: Date
    public var subject: String
    public var id: String { ref }
    /// Name without the remote prefix.
    public var shortName: String {
        isRemote ? String(name.drop(while: { $0 != "/" }).dropFirst()) : name
    }
    public var remote: String? { isRemote ? String(name.prefix(while: { $0 != "/" })) : nil }
}

public struct Commit: Identifiable, Hashable, Sendable {
    public var sha: String
    public var short: String
    public var author: String
    public var email: String
    public var date: Date
    public var parents: [String]
    public var tags: [String]
    public var subject: String
    public var body: String
    public var id: String { sha }
}

public struct Stash: Identifiable, Hashable, Sendable {
    public var ref: String             // stash@{0}
    public var sha: String
    public var date: Date
    public var message: String
    public var id: String { sha }
}

public struct PullRequest: Identifiable, Decodable, Hashable, Sendable {
    public struct Author: Decodable, Hashable, Sendable { public var login: String }
    public var number: Int
    public var title: String
    public var headRefName: String
    public var isDraft: Bool
    public var url: String
    public var author: Author
    public var checks: Checks
    public var id: Int { number }

    enum Key: String, CodingKey { case number, title, headRefName, isDraft, url, author, statusCheckRollup }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: Key.self)
        number = try c.decode(Int.self, forKey: .number)
        title = try c.decode(String.self, forKey: .title)
        headRefName = try c.decode(String.self, forKey: .headRefName)
        isDraft = try c.decode(Bool.self, forKey: .isDraft)
        url = try c.decode(String.self, forKey: .url)
        author = try c.decode(Author.self, forKey: .author)
        checks = Checks(try c.decodeIfPresent([CheckEntry].self, forKey: .statusCheckRollup) ?? [])
    }
}

public struct HostedRepo: Identifiable, Decodable, Hashable, Sendable {
    public var nameWithOwner: String
    public var isPrivate: Bool
    public var url: String
    public var id: String { nameWithOwner }
}

public enum Outcome: Sendable { case done, conflicts, nothing }
public enum Side: Sendable { case ours, theirs }

public struct MergePreview: Sendable {
    public var commits: Int
    public var conflicts: [String]
}
