import Foundation

extension Git {
    public func branches() async throws -> [Branch] {
        let f = [
            "%(refname)", "%(HEAD)", "%(upstream:short)", "%(upstream:remotename)",
            "%(upstream:remoteref)", "%(committerdate:unix)", "%(symref)", "%(worktreepath)",
            "%(contents:subject)",
        ]
        let r = try await run([
            "for-each-ref", "--sort=-committerdate", "--format=" + f.joined(separator: "%1f"),
            "refs/heads", "refs/remotes",
        ])
        return r.text.split(separator: "\n").compactMap { row in
            let c = row.split(separator: "\u{1f}", maxSplits: 8, omittingEmptySubsequences: false)
                .map(String.init)
            guard c.count == 9, c[6].isEmpty else { return nil }
            let remote = c[0].hasPrefix("refs/remotes/")
            return Branch(
                ref: c[0],
                name: String(c[0].dropFirst(remote ? 13 : 11)),
                isRemote: remote,
                isHead: c[1] == "*",
                worktree: c[1] == "*" || c[7].isEmpty ? nil : c[7],
                upstream: c[2].isEmpty ? nil : c[2],
                upstreamRemote: c[3].isEmpty ? nil : c[3],
                upstreamRef: c[4].isEmpty ? nil : c[4],
                date: Date(timeIntervalSince1970: Double(c[5]) ?? 0),
                subject: c[8]
            )
        }
    }

    public func defaultBranch(_ all: [Branch]) async -> String? {
        if let s = await line(["symbolic-ref", "-q", "refs/remotes/origin/HEAD"]) {
            return s.replacingOccurrences(of: "refs/remotes/origin/", with: "")
        }
        let names = Set(all.map(\.shortName))
        return ["main", "master", "develop", "trunk"].first(where: names.contains)
    }

    public func recentBranches() async -> [String] {
        let t = await Self.exec(["reflog", "-n", "300", "--format=%gs", "HEAD", "--"], cwd: root)
            .text
        var seen: [String] = []
        for l in t.split(separator: "\n") where l.hasPrefix("checkout: moving from ") {
            guard let to = l.components(separatedBy: " to ").last, !seen.contains(to) else {
                continue
            }
            seen.append(to)
        }
        return seen
    }

    public func switchTo(_ b: Branch, locals: [Branch]) async throws {
        if b.isRemote, !locals.contains(where: { !$0.isRemote && $0.name == b.shortName }) {
            try await run(["switch", "--track", "-c", b.shortName, b.name])
        } else {
            try await run(["switch", b.shortName])
        }
    }

    public func createBranch(_ name: String, from: String?, checkout: Bool = true) async throws {
        try await run(["check-ref-format", "--branch", name])
        try await run(
            (checkout ? ["switch", "--no-track", "-c", name] : ["branch", "--no-track", name])
                + (from.map { [$0] } ?? [])
        )
    }

    public func renameBranch(_ old: String, to new: String) async throws {
        try await run(["branch", "-m", "--", old, new])
    }

    public func deleteBranch(_ b: Branch, alsoRemote: Bool) async throws {
        if b.isRemote {
            try await run(
                Self.authArgs() + [
                    "push", b.remote ?? "origin", "--delete", "refs/heads/" + b.shortName,
                ]
            )
            return
        }
        if alsoRemote, let r = b.upstreamRemote, let ref = b.upstreamRef {
            try await run(Self.authArgs() + ["push", r, "--delete", ref])
        }
        try await run(["branch", "-D", "--", b.name])
    }

    public func isMerged(_ ref: String) async -> Bool {
        await Self.exec(["merge-base", "--is-ancestor", ref, "HEAD"], cwd: root).status == 0
    }
}
