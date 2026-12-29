import Foundation
import GitCore

struct RepoSnapshot {
    var status: Status
    var operation: GitOperation?
    var operationBranch: String?
    var branches: [Branch]
    var defaultBranch: String?
    var recent: [String]
    var stashes: [Stash]
    var remote: String?
    var webURL: URL?
    var unpushed: Set<String>
    var lastFetch: Date?

    static func read(_ repo: Repo) async throws -> RepoSnapshot {
        guard repo.exists else { throw GitError("This folder has been moved or deleted.") }
        let git = Git(repo.path)
        async let status = git.status()
        async let branches = git.branches()
        async let stashes = git.stashes()
        async let operation = git.operation()
        async let remotes = git.remotes()
        async let recent = git.recentBranches()

        let head = try await branches.first(where: \.isHead)
        let names = await remotes
        let remote = head?.upstreamRemote ?? (names.contains("origin") ? "origin" : names.first)
        var url: String?
        if let remote { url = await git.remoteURL(remote) }

        return RepoSnapshot(
            status: try await status,
            operation: await operation?.0,
            operationBranch: await operation?.1,
            branches: try await branches,
            defaultBranch: await git.defaultBranch(try await branches),
            recent: await recent,
            stashes: await stashes,
            remote: remote,
            webURL: url.flatMap(Git.webURL),
            unpushed: await git.unpushed(upstream: try await status.upstream),
            lastFetch: modificationDate(of: await git.gitDir() + "/FETCH_HEAD")
        )
    }

    private static func modificationDate(of path: String) -> Date? {
        let attributes = try? FileManager.default.attributesOfItem(atPath: path)
        return attributes?[.modificationDate] as? Date
    }
}
