import Foundation
import GitCore

func testNewFileCommits(_ report: Report, _ fixture: Fixture) async throws {
    let git = fixture.git
    try await git.commit(message: "rest", files: try await git.status().files)
    fixture.write("new.txt", "one\r\ntwo\r\nthree")
    let f = try await git.status().files[0]
    let d = try await git.diff(f)
    report.check(d.added == 3, "CRLF lines are separate")
    try await git.commit(
        message: "new partial",
        files: [f],
        partial: ["new.txt": (d, [d.lines.first { $0.text == "two" }!.id])]
    )
    report.check(
        await fixture.head("new.txt") == "one\r\nthree",
        "partial commit of a new CRLF file"
    )
    try await git.commit(message: "amended", files: try await git.status().files, amend: true)
    report.check(await fixture.head("new.txt") == "one\r\ntwo\r\nthree", "amend")
}
