import Foundation
import GitCore

func testRewrites(_ report: Report, _ fixture: Fixture) async throws {
    let odd = fixture.oddFolder
    try await Git.initialize(at: odd)
    let w = Git(odd)
    try await w.setConfig("user.name", "Test")
    try await w.setConfig("user.email", "t@example.com")
    try await w.setConfig("commit.gpgsign", "false")
    try await w.setConfig("rebase.autosquash", "true")
    try await w.setConfig("rebase.missingCommitsCheck", "error")
    for n in ["a", "b", "c", "d"] {
        try n.write(toFile: odd + "/" + n, atomically: true, encoding: .utf8)
        try await w.commit(
            message: n == "d" ? "fixup! a" : "add \(n)\n\n# body \(n)",
            files: try await w.status().files
        )
    }
    let shas = try await w.log().map(\.sha)
    try "wip".write(toFile: odd + "/a", atomically: true, encoding: .utf8)
    try "new".write(toFile: odd + "/untracked", atomically: true, encoding: .utf8)
    let done = try await w.rewrite(
        onto: shas[3],
        [
            RewriteGroup(commits: [shas[1]]),
            RewriteGroup(commits: [shas[2], shas[0]], message: "b and d\n\n# kept"),
        ]
    )
    var now = try await w.log()
    report.check(
        done.outcome == .done && now.map(\.subject) == ["b and d", "add c", "add a"]
            && now[0].body == "# kept" && now[1].body == "# body c",
        "reorder, squash and reword"
    )
    let dirty = try await w.status().files.map(\.path)
    report.check(
        dirty == ["a", "untracked"] && done.canUndo,
        "uncommitted work survives a rewrite"
    )
    try await w.undoRewrite(done)
    now = try await w.log()
    let restored = try await w.status().files.map(\.path)
    report.check(now.map(\.sha) == shas && restored == ["a", "untracked"], "undo a rewrite")
    let rooted = try await w.rewrite(
        onto: nil,
        [RewriteGroup(commits: [shas[3], shas[2], shas[1], shas[0]], message: "all")]
    )
    now = try await w.log()
    report.check(rooted.canUndo && now.map(\.subject) == ["all"], "squash down to the first commit")
    do {
        _ = try await w.rewrite(onto: nil, [RewriteGroup(commits: [shas[3]])])
        report.check(false, "stale rewrite refused")
    } catch { report.check(true, "stale rewrite refused") }
}
