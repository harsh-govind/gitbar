import Foundation
import GitCore

func testStashes(_ report: Report, _ fixture: Fixture) async throws {
    let git = fixture.git
    fixture.write("later.txt", "wip\n")
    fixture.write("u.txt", "u")
    try await git.stash(message: "wip")
    let st = await git.stashes()
    report.check(st.count == 1 && fixture.read("u.txt") == nil, "stash includes untracked files")
    report.check(await git.stashFiles(st[0]).sorted() == ["later.txt", "u.txt"], "stash contents")
    report.check(
        try await git.popStash(st[0]) == .done && fixture.read("u.txt") == "u",
        "restore stash"
    )
    try await git.discard(try await git.status().files)
}
