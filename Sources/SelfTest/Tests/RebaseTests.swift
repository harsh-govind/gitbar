import Foundation
import GitCore

func testRebases(_ report: Report, _ fixture: Fixture) async throws {
    let git = fixture.git
    try await git.createBranch("topic", from: "HEAD~1")
    fixture.write("later.txt", "topic\n")
    try await git.commit(message: "topic work", files: try await git.status().files)
    report.check(try await git.rebase(onto: "main") == .conflicts, "rebase conflicts")
    report.check(await git.operation()?.1 == "topic", "rebase knows its branch")
    fixture.write("later.txt", "resolved\n")
    report.check(try await git.continueOperation(.rebase) == .done, "rebase continues")
    fixture.write("t2.txt", "t2")
    try await git.commit(message: "t2", files: try await git.status().files)
    let t2 = try await git.log()[0]
    try await git.switchTo(try await fixture.branch("main"), locals: try await git.branches())
    report.check(
        try await git.cherryPick([t2]) == .done && fixture.read("t2.txt") == "t2",
        "cherry-pick"
    )
    report.check(
        try await git.revert(try await git.log()[0]) == .done && fixture.read("t2.txt") == nil,
        "revert"
    )
    report.check(
        try await git.squashMerge("topic") == .done && fixture.read("later.txt") == "resolved\n",
        "squash merge"
    )
    report.check(try await git.log()[0].parents.count == 1, "squash makes one plain commit")
}
