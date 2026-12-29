import Foundation
import GitCore

func testRewriteConflicts(_ report: Report, _ fixture: Fixture) async throws {
    let odd = fixture.oddFolder
    let w = Git(odd)
    try await w.discard(try await w.status().files)
    for v in ["1", "2"] {
        try v.write(toFile: odd + "/a", atomically: true, encoding: .utf8)
        try await w.commit(message: v, files: try await w.status().files)
    }
    let two = try await w.log().map(\.sha)
    let clash = try await w.rewrite(
        onto: two[2],
        [RewriteGroup(commits: [two[0]]), RewriteGroup(commits: [two[1]])]
    )
    let paused = await w.operation()?.0
    report.check(clash.outcome == .conflicts && paused == .rebase, "a conflicting reorder pauses")
    try await w.abort(.rebase)
    let now = try await w.log()
    report.check(now.map(\.sha) == two, "aborting it restores the commits")
}
