import Foundation

extension Git {
    public func hasMarkers(_ path: String) -> Bool {
        guard let d = FileManager.default.contents(atPath: root + "/" + path) else { return false }
        return d.starts(with: Data("<<<<<<< ".utf8)) || d.range(of: Data("\n<<<<<<< ".utf8)) != nil
    }

    public func resolve(_ f: FileChange, using side: Side) async throws {
        let gone: Set<String> = side == .ours ? ["DU", "DD", "UA"] : ["UD", "DD", "AU"]
        if gone.contains(f.conflict) {
            try await run(Self.literal + ["rm", "-q", "-f", "--", f.path])
        } else {
            try await run(
                Self.literal + ["checkout", side == .ours ? "--ours" : "--theirs", "--", f.path]
            )
            try await run(Self.literal + ["add", "-f", "--", f.path])
        }
    }

    public func markResolved(_ paths: [String]) async throws { try await stage(paths) }

    public func continueOperation(_ op: GitOperation) async throws -> Outcome {
        let conflicted = try await status().files.filter { $0.kind == .conflicted }.map(\.path)
        if let bad = conflicted.first(where: hasMarkers) {
            throw GitError("\(bad) still has conflict markers.")
        }
        if !conflicted.isEmpty { try await stage(conflicted) }
        if op == .merge {
            try await run(["commit", "--no-edit"])
            return .done
        }
        if op == .cherryPick { return try await pick(["cherry-pick", "--continue"]) }
        return try await outcome([op.rawValue, "--continue"])
    }

    public func abort(_ op: GitOperation) async throws { try await run([op.rawValue, "--abort"]) }
}
