import Foundation
import GitCore

func testCommits(_ report: Report, _ fixture: Fixture) async throws {
    let git = fixture.git
    let ten = (1...30).map { "line \($0)" }.joined(separator: "\n") + "\n"
    fixture.write("a.txt", ten)
    fixture.write("späce [x] *.txt", "hi\n")
    fixture.write("later.txt", "later\n")
    var s = try await git.status()
    report.check(s.oid == nil && s.files.count == 3, "status before first commit")
    report.check(
        try await git.diff(s.files.first { $0.path == "a.txt" }!).added == 30,
        "untracked diff"
    )
    try await git.commit(message: "first", files: s.files.filter { $0.path != "later.txt" })
    s = try await git.status()
    report.check(
        s.files.map(\.path) == ["later.txt"] && s.branch == "main",
        "only chosen files are committed"
    )
    try await git.commit(message: "second\n\nbody text", files: s.files)
    let log = try await git.log()
    report.check(log.count == 2 && log[0].subject == "second" && log[0].body == "body text", "log")
    report.check(
        try await git.files(in: CommitSpan(log[1])).count == 2,
        "files in fixture.root commit"
    )
}
