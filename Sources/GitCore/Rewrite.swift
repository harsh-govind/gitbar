import Foundation

/// Commits that become one, oldest first. `message` replaces the message; nil keeps the first commit's.
public struct RewriteGroup: Equatable, Sendable {
    public var commits: [String]
    public var message: String?
    public init(commits: [String], message: String? = nil) { self.commits = commits; self.message = message }
}

public struct RewriteResult: Sendable {
    public var outcome: Outcome
    public var before: String, after: String
    /// True when the files ended up exactly as they were, so going back only means moving the branch.
    public var canUndo: Bool
}

extension Git {
    /// Rebuilds the newest commits in the given order and grouping, oldest first. `base` is the commit below them, or nil for none.
    public func rewrite(onto base: String?, _ groups: [RewriteGroup]) async throws -> RewriteResult {
        guard let before = await line(["rev-parse", "HEAD"]) else { throw GitError("There are no commits yet.") }
        let range = base.map { "\($0)..HEAD" } ?? "HEAD"
        let present = try await run(["rev-list", range, "--"]).text.split(separator: "\n").map(String.init)
        let merges = try await run(["rev-list", "--merges", range, "--"]).text
        let wanted = groups.flatMap(\.commits)
        guard merges.isEmpty, present.count == wanted.count, Set(present) == Set(wanted) else {
            throw GitError("The commits changed in the meantime. Open this again and retry.")
        }

        // Kept in the git folder: a conflict can pause this for as long as it takes to resolve.
        let dir = await gitDir() + "/gitbar-rewrite"
        let fm = FileManager.default
        try? fm.removeItem(atPath: dir)
        try fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
        func quoted(_ s: String) -> String { "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'" }
        var todo: [String] = []
        for (i, g) in groups.enumerated() where !g.commits.isEmpty {
            todo.append("pick " + g.commits[0])
            todo += g.commits.dropFirst().map { "fixup " + $0 }
            if let m = g.message {
                let file = "\(dir)/message-\(i)"
                try m.write(toFile: file, atomically: true, encoding: .utf8)
                todo.append("exec \(quoted(Self.exe)) commit --quiet --amend --no-verify --allow-empty -F \(quoted(file))")
            }
        }
        try (todo.joined(separator: "\n") + "\n").write(toFile: dir + "/todo", atomically: true, encoding: .utf8)

        let args = ["-c", "sequence.editor=cp " + quoted(dir + "/todo"), "rebase", "-i", "--autostash", "--no-autosquash", "--no-rebase-merges",
                    "--no-update-refs", "--empty=keep"] + (base.map { [$0] } ?? ["--root"])
        var env = Self.env()
        env["GIT_SEQUENCE_EDITOR"] = nil   // it would win over sequence.editor
        let r = await Shell.run(Self.exe, args, cwd: root, env: env)
        if r.status != 0 {
            if try await status().files.contains(where: { $0.kind == .conflicted }) {
                return RewriteResult(outcome: .conflicts, before: before, after: "", canUndo: false)
            }
            if await operation()?.0 == .rebase { try? await abort(.rebase) }
            throw Self.failure(r)
        }
        try? fm.removeItem(atPath: dir)
        let after = await line(["rev-parse", "HEAD"]) ?? ""
        let same = await Self.exec(["diff", "--quiet", before, after, "--"], cwd: root).status == 0
        return RewriteResult(outcome: .done, before: before, after: after, canUndo: same)
    }

    /// Puts the branch back where it was before a rewrite, leaving every file alone.
    public func undoRewrite(_ r: RewriteResult) async throws {
        guard r.canUndo, await line(["rev-parse", "HEAD"]) == r.after else { throw GitError("There are newer commits, so this can't be undone here.") }
        try await run(["reset", "--soft", r.before])
    }
}
