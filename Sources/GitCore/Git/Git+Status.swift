import Foundation

extension Git {
    public func status() async throws -> Status {
        let r = try await run([
            "status", "--porcelain=v2", "-z", "--branch", "--untracked-files=all",
        ])
        return Self.parseStatus(r.out)
    }

    public func gitDir() async -> String {
        await line(["rev-parse", "--absolute-git-dir"]) ?? root + "/.git"
    }

    public func operation() async -> (GitOperation, String?)? {
        let d = await gitDir()
        let fm = FileManager.default
        for dir in ["rebase-merge", "rebase-apply"] where fm.fileExists(atPath: "\(d)/\(dir)") {
            let head = (try? String(contentsOfFile: "\(d)/\(dir)/head-name", encoding: .utf8))?
                .trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(
                    of: "refs/heads/",
                    with: ""
                )
            return (.rebase, head)
        }
        if fm.fileExists(atPath: d + "/MERGE_HEAD") { return (.merge, nil) }
        if fm.fileExists(atPath: d + "/CHERRY_PICK_HEAD") { return (.cherryPick, nil) }
        if fm.fileExists(atPath: d + "/REVERT_HEAD") { return (.revert, nil) }
        return nil
    }
}
