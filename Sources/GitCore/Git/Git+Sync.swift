extension Git {
    public typealias Progress = @Sendable (String) -> Void

    public func fetch(_ p: Progress? = nil) async throws {
        try await run(Self.authArgs() + ["fetch", "--all", "--prune", "--progress"], onProgress: p)
    }

    public func pull(rebase: Bool = false, _ p: Progress? = nil) async throws -> Outcome {
        var flag: [String] = rebase ? ["--rebase"] : []
        if !rebase, await line(["config", "pull.rebase"]) == nil { flag = ["--no-rebase"] }
        let r = await Self.exec(
            Self.authArgs() + ["pull", "--no-edit", "--progress"] + flag,
            cwd: root,
            onProgress: p
        )
        if r.status == 0 { return .done }
        if try await status().files.contains(where: { $0.kind == .conflicted }) {
            return .conflicts
        }
        throw Self.failure(r)
    }

    public func pullFastForward() async throws {
        try await run(Self.authArgs() + ["pull", "--ff-only", "--no-rebase"])
    }

    public func push(
        _ branch: String,
        upstream: (remote: String, ref: String)?,
        remote: String,
        force: Bool = false,
        _ p: Progress? = nil
    ) async throws {
        var a = Self.authArgs() + ["push", "--progress", "--follow-tags"]
        if force { a.append("--force-with-lease") }
        if let u = upstream {
            a += [u.remote, "refs/heads/\(branch):\(u.ref)"]
        } else {
            a += ["--set-upstream", remote, "refs/heads/\(branch):refs/heads/\(branch)"]
        }
        try await run(a, onProgress: p)
    }
}
