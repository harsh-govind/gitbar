import Foundation

extension Git {
    public func cherryPick(_ commits: [Commit]) async throws -> Outcome {
        let hasMerge = commits.contains { $0.parents.count > 1 }
        guard commits.count == 1 || !hasMerge else {
            throw GitError("Merge commits can't be picked together with others. Pick them alone.")
        }
        let before = await line(["rev-parse", "HEAD"])
        let result = try await pick(
            ["cherry-pick"] + (hasMerge ? ["-m", "1"] : []) + commits.map(\.sha)
        )
        let isUnchanged = await line(["rev-parse", "HEAD"]) == before
        return result == .done && isUnchanged ? .nothing : result
    }

    func pick(_ arguments: [String]) async throws -> Outcome {
        let result = await Self.exec(arguments, cwd: root)
        if result.status == 0 { return .done }
        if try await status().files.contains(where: { $0.kind == .conflicted }) {
            return .conflicts
        }
        if await operation()?.0 == .cherryPick, await isIndexClean() {
            return try await pick(["cherry-pick", "--skip"])
        }
        if FileManager.default.fileExists(atPath: await gitDir() + "/sequencer") {
            try? await abort(.cherryPick)
        }
        throw Self.failure(result)
    }

    private func isIndexClean() async -> Bool {
        await Self.exec(["diff", "--cached", "--quiet", "HEAD"], cwd: root).status == 0
    }
}
