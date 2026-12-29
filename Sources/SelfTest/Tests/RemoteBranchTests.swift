import Foundation
import GitCore

func testRemoteBranches(_ report: Report, _ fixture: Fixture) async throws {
    let git = fixture.git
    try await git.tag("v1", at: "HEAD")
    report.check(try await git.log()[0].tags == ["v1"], "tag")
    try await git.push("topic", upstream: nil, remote: "origin")
    try await git.deleteBranch(try await fixture.branch("topic"), alsoRemote: true)
    report.check(
        try await git.branches().filter { $0.shortName == "topic" }.isEmpty,
        "delete branch here and on remote"
    )
    let c = Git(fixture.folder + "/clone")
    try await c.fetch()
    try await c.run(["push", "origin", "main:refs/heads/remote-only"])
    try await git.fetch()
    try await git.switchTo(
        try await fixture.branch("origin/remote-only"),
        locals: try await git.branches()
    )
    report.check(
        try await git.status().upstream == "origin/remote-only",
        "check out a remote branch"
    )
    report.check(await git.recentBranches().first == "remote-only", "recent branches")
}
