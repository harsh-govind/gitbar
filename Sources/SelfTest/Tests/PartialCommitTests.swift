import Foundation
import GitCore

func testPartialCommits(_ report: Report, _ fixture: Fixture) async throws {
    let git = fixture.git
    let ten = (1...30).map { "line \($0)" }.joined(separator: "\n") + "\n"
    fixture.write(
        "a.txt",
        ten.replacingOccurrences(of: "line 2\n", with: "line two\nextra\n").replacingOccurrences(
            of: "line 28\n",
            with: "line 28!\n"
        )
    )
    var f = try await git.status().files[0]
    var d = try await git.diff(f)
    report.check(d.lines.filter { $0.kind == .hunk }.count == 2 && d.canSelectLines, "two hunks")
    var skip = Set(d.changes(inHunk: d.lines.last { $0.kind == .hunk }!.id))
    skip.insert(d.lines.first { $0.text == "extra" }!.id)
    try await git.commit(message: "partial", files: [f], partial: ["a.txt": (d, skip)])
    report.check(
        await fixture.head("a.txt") == ten.replacingOccurrences(of: "line 2\n", with: "line two\n"),
        "partial commit holds only chosen lines"
    )
    report.check(
        fixture.read("a.txt")!.contains("extra") && fixture.read("a.txt")!.contains("line 28!"),
        "left-out lines stay in the working copy"
    )
}
