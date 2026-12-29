import Foundation
import GitCore

func testSync(_ report: Report, _ fixture: Fixture) async throws {
    let git = fixture.git
    let bare = fixture.remote
    _ = await Shell.run("/usr/bin/git", ["init", "-q", "--bare", "-b", "main", bare])
    try await git.setRemote("origin", url: bare)
    report.check(await git.unpushed(upstream: nil).count > 3, "unpushed commits listed")
    try await git.push("main", upstream: nil, remote: "origin")
    let s = try await git.status()
    report.check(s.upstream == "origin/main" && s.ahead == 0, "publish branch")
    try await Git.clone(bare, to: fixture.folder + "/clone") { _ in }
    let c = Git(fixture.folder + "/clone")
    try await c.setConfig("user.name", "Other")
    try await c.setConfig("user.email", "o@example.com")
    try await c.setConfig("commit.gpgsign", "false")
    try "c".write(toFile: fixture.folder + "/clone/c.txt", atomically: true, encoding: .utf8)
    try await c.commit(message: "from clone", files: try await c.status().files)
    report.check(try await c.status().ahead == 1, "ahead count")
    try await c.push("main", upstream: ("origin", "refs/heads/main"), remote: "origin")
    try await git.fetch()
    report.check(try await git.status().behind == 1, "behind count")
    fixture.write("c.txt", "mine")
    do {
        try await git.pullFastForward()
        report.check(false, "fast-forward pull never overwrites local files")
    } catch {
        report.check(
            fixture.read("c.txt") == "mine",
            "fast-forward pull never overwrites local files"
        )
    }
    try FileManager.default.removeItem(atPath: fixture.root + "/c.txt")
    try await git.pullFastForward()
    report.check(fixture.read("c.txt") == "c", "pull")
    report.check(
        try await git.pull() == .nothing || fixture.read("c.txt") == "c",
        "pull when up to date"
    )
}
