import Foundation

extension Git {
    public func log(_ ref: String = "HEAD", skip: Int = 0, limit: Int = 100) async throws
        -> [Commit]
    {
        let f = ["%H", "%h", "%an", "%ae", "%at", "%P", "%D", "%s", "%b"].joined(separator: "%x1f")
        let r = try await run([
            "log", "-z", "--format=" + f, "--skip=\(skip)", "-n", "\(limit)", ref, "--",
        ])
        return r.out.split(separator: 0).compactMap { rec in
            let c = String(decoding: rec, as: UTF8.self).split(
                separator: "\u{1f}",
                maxSplits: 8,
                omittingEmptySubsequences: false
            ).map(String.init)
            guard c.count == 9 else { return nil }
            return Commit(
                sha: c[0],
                short: c[1],
                author: c[2],
                email: c[3],
                date: Date(timeIntervalSince1970: Double(c[4]) ?? 0),
                parents: c[5].split(separator: " ").map(String.init),
                tags: c[6].components(separatedBy: ", ").filter { $0.hasPrefix("tag: ") }.map {
                    String($0.dropFirst(5))
                },
                subject: c[7],
                body: c[8].trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
    }

    public func unpushed(upstream: String?) async -> Set<String> {
        let r = await Self.exec(
            ["rev-list", "-n", "1000", "HEAD", "--not"] + (upstream.map { [$0] } ?? ["--remotes"]),
            cwd: root
        )
        return r.status == 0 ? Set(r.text.split(separator: "\n").map(String.init)) : []
    }

    public func checkoutCommit(_ sha: String) async throws {
        try await run(["switch", "--detach", sha])
    }

    public func reset(to sha: String) async throws {
        try await run(["reset", "--mixed", "-q", sha])
    }

    public func tag(_ name: String, at sha: String) async throws {
        try await run(["tag", "-a", "-m", name, "--", name, sha])
    }

    public func deleteTag(_ name: String) async throws { try await run(["tag", "-d", "--", name]) }
}
