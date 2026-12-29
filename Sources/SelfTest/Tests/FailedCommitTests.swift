import Foundation
import GitCore

func testFailedCommits(_ report: Report, _ fixture: Fixture) async throws {
    let git = fixture.git
    let f = try await git.status().files[0]
    let d = try await git.diff(f)
    let one = Set([d.lines.first { $0.isChange }!.id])
    fixture.write("a.txt", fixture.read("a.txt")! + "more\n")
    do {
        try await git.commit(message: "x", files: [f], partial: ["a.txt": (d, one)])
        report.check(false, "stale selection rejected")
    } catch { report.check(true, "stale selection rejected") }
    try await git.run(["add", "a.txt"])
    let before = try await git.run(["write-tree"]).text
    let hook = fixture.root + "/.git/hooks/pre-commit"
    try "#!/bin/sh\necho nope >&2; exit 1\n".write(toFile: hook, atomically: true, encoding: .utf8)
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: hook)
    do {
        try await git.commit(message: "x", files: [])
        report.check(false, "hook failure reported")
    } catch { report.check(error.localizedDescription.contains("nope"), "hook failure reported") }
    report.check(
        try await git.run(["write-tree"]).text == before,
        "index restored after a failed commit"
    )
    try FileManager.default.removeItem(atPath: hook)
}
