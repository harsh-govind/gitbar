import Foundation
import GitCore

func testCherryPicks(_ report: Report) async throws {
    let fixture = try await Fixture()
    defer { fixture.remove() }
    let git = fixture.git
    func commit(_ file: String, _ text: String, _ message: String) async throws {
        fixture.write(file, text)
        try await git.commit(message: message, files: try await git.status().files)
    }
    func switchTo(_ name: String) async throws {
        try await git.switchTo(try await fixture.branch(name), locals: try await git.branches())
    }

    try await commit("base", "base", "base")
    try await git.createBranch("source", from: nil)
    try await commit("one", "1", "one")
    try await commit("two", "2", "two")
    try await commit("base", "theirs", "three")
    let source = try await git.log("HEAD", limit: 3)
    let span = CommitSpan(newestFirst: source)!
    report.check(
        try await git.files(in: span).map(\.path) == ["base", "one", "two"],
        "several commits show as one change"
    )
    let changed = try await git.files(in: span)[0]
    report.check(try await git.diff(changed, in: span).added == 1, "diff across several commits")
    report.check(
        CommitSpan(newestFirst: [source[0], source[2]]) == nil,
        "commits with a gap aren't combined"
    )

    try await switchTo("main")
    try await commit("one", "1", "already here")
    let picked = try await git.cherryPick([source[2], source[1]])
    let subjects = try await git.log().map(\.subject)
    report.check(
        picked == .done && subjects == ["two", "already here", "base"],
        "picking skips what is already there"
    )
    report.check(try await git.cherryPick([source[1]]) == .nothing, "nothing left to pick")

    fixture.write("base", "dirty")
    let before = try await git.log()[0].sha
    do {
        _ = try await git.cherryPick([source[0]])
        report.check(false, "picking never overwrites local changes")
    } catch {
        let head = try await git.log()[0].sha
        let operation = await git.operation()
        report.check(
            fixture.read("base") == "dirty" && head == before && operation == nil,
            "picking never overwrites local changes"
        )
    }
    try await commit("base", "ours", "ours")
    try await switchTo("source")
    try await commit("four", "4", "four")
    let later = try await git.log(limit: 2)
    try await switchTo("main")
    report.check(try await git.cherryPick(later.reversed()) == .conflicts, "picking can pause")
    let conflicted = try await git.status().files.first { $0.kind == .conflicted }!
    try await git.resolve(conflicted, using: .ours)
    let finished = try await git.continueOperation(.cherryPick)
    let left = await git.operation()
    report.check(
        finished == .done && fixture.read("four") == "4" && left == nil,
        "picking continues with the remaining commits"
    )
}
