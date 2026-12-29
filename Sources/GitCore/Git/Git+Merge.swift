import Foundation

extension Git {
    func outcome(_ args: [String]) async throws -> Outcome {
        let r = await Self.exec(args, cwd: root)
        if r.status == 0 {
            return r.text.contains("Already up to date") || r.text.contains("is up to date")
                ? .nothing : .done
        }
        if try await status().files.contains(where: { $0.kind == .conflicted }) {
            return .conflicts
        }
        throw Self.failure(r)
    }

    public func merge(_ ref: String) async throws -> Outcome {
        try await outcome(["merge", "--no-edit", ref])
    }

    public func squashMerge(_ ref: String) async throws -> Outcome {
        let o = try await outcome(["merge", "--squash", ref])
        guard o == .done else { return o }
        if await Self.exec(["diff", "--cached", "--quiet"], cwd: root).status == 0 {
            return .nothing
        }
        try await run(["commit", "--no-edit"])
        return .done
    }

    public func rebase(onto ref: String) async throws -> Outcome {
        try await outcome(["rebase", ref])
    }

    public func cherryPick(_ c: Commit) async throws -> Outcome {
        try await outcome(["cherry-pick"] + (c.parents.count > 1 ? ["-m", "1"] : []) + [c.sha])
    }

    public func revert(_ c: Commit) async throws -> Outcome {
        try await outcome(
            ["revert", "--no-edit"] + (c.parents.count > 1 ? ["-m", "1"] : []) + [c.sha]
        )
    }

    public func previewMerge(_ ref: String) async throws -> MergePreview {
        let n =
            Int(
                try await run(["rev-list", "--count", "HEAD..\(ref)", "--"]).text
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            ) ?? 0
        guard n > 0 else { return MergePreview(commits: 0, conflicts: []) }
        let r = try await run(
            ["merge-tree", "--write-tree", "--name-only", "--no-messages", "-z", "HEAD", ref],
            ok: [0, 1]
        )
        let names = r.out.split(separator: 0).dropFirst().map {
            String(decoding: $0, as: UTF8.self)
        }
        return MergePreview(commits: n, conflicts: r.status == 1 ? Array(names) : [])
    }
}
