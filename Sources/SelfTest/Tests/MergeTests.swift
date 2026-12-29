import Foundation
import GitCore

func testMerges(_ report: Report, _ fixture: Fixture) async throws {
    let git = fixture.git
    try await git.createBranch("feature/x", from: nil)
    fixture.write("later.txt", "feature\n")
    try await git.commit(message: "on feature", files: try await git.status().files)
    try await git.switchTo(try await fixture.branch("main"), locals: try await git.branches())
    report.check(try await git.previewMerge("feature/x").conflicts.isEmpty, "clean merge preview")
    fixture.write("later.txt", "main\n")
    try await git.commit(message: "on main", files: try await git.status().files)
    let pre = try await git.previewMerge("feature/x")
    report.check(pre.commits == 1 && pre.conflicts == ["later.txt"], "conflict predicted")
    report.check(try await git.merge("feature/x") == .conflicts, "merge conflicts")
    report.check(await git.operation()?.0 == .merge, "merge in progress")
    do {
        _ = try await git.continueOperation(.merge)
        report.check(false, "markers block continue")
    } catch { report.check(true, "markers block continue") }
    try await git.abort(.merge)
    report.check(
        await git.operation() == nil && fixture.read("later.txt") == "main\n",
        "abort merge"
    )
    _ = try await git.merge("feature/x")
    try await git.resolve(
        try await git.status().files.first { $0.kind == .conflicted }!,
        using: .theirs
    )
    report.check(
        try await git.continueOperation(.merge) == .done
            && fixture.read("later.txt") == "feature\n",
        "resolve and finish merge"
    )
    report.check(try await git.log()[0].parents.count == 2, "merge commit has two parents")
}
