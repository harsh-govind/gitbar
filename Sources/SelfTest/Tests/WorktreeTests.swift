import Foundation
import GitCore

func testWorktrees(_ report: Report, _ fixture: Fixture) async throws {
    let git = fixture.git
    let path = fixture.folder + "/linked"
    try await git.run(["worktree", "add", "-b", "linked", path])
    let top = await Git.topLevel(of: path)
    let linked = try await fixture.branch("linked")
    report.check(top != nil && linked.worktree == top, "branch in another worktree")
    let others = try await git.branches().filter { $0.name != "linked" }
    report.check(others.allSatisfy { $0.worktree == nil }, "branches without another worktree")
    let inside = try await Git(path).branches()
    report.check(
        inside.first(where: \.isHead)?.name == "linked"
            && inside.first(where: \.isHead)?.worktree == nil,
        "current branch inside a worktree"
    )
    try await git.run(["worktree", "remove", path])
    try await git.deleteBranch(try await fixture.branch("linked"), alsoRemote: false)
}
