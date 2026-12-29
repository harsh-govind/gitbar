import Foundation

extension Git {
    public func stashes() async -> [Stash] {
        let r = await Self.exec(
            ["stash", "list", "-z", "--format=%gd%x1f%H%x1f%ct%x1f%gs"],
            cwd: root
        )
        return r.out.split(separator: 0).compactMap {
            let c = String(decoding: $0, as: UTF8.self).split(
                separator: "\u{1f}",
                maxSplits: 3,
                omittingEmptySubsequences: false
            ).map(String.init)
            return c.count == 4
                ? Stash(
                    ref: c[0],
                    sha: c[1],
                    date: Date(timeIntervalSince1970: Double(c[2]) ?? 0),
                    message: c[3]
                ) : nil
        }
    }

    public func stash(message: String) async throws {
        try await run(["stash", "push", "--include-untracked", "-m", message])
    }

    func stashRef(_ s: Stash) async throws -> String {
        guard let ref = await stashes().first(where: { $0.sha == s.sha })?.ref else {
            throw GitError("That stash no longer exists.")
        }
        return ref
    }

    public func popStash(_ s: Stash) async throws -> Outcome {
        try await outcome(["stash", "pop", stashRef(s)])
    }

    public func dropStash(_ s: Stash) async throws {
        try await run(["stash", "drop", stashRef(s)])
    }

    public func stashFiles(_ s: Stash) async -> [String] {
        await Self.exec(
            ["stash", "show", "--include-untracked", "--name-only", "-z", s.sha],
            cwd: root
        ).out.split(separator: 0).map { String(decoding: $0, as: UTF8.self) }
    }
}
