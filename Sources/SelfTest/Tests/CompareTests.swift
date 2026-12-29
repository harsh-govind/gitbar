import Foundation
import GitCore

func testCompare(_ report: Report) async throws {
    let fixture = try await Fixture()
    defer { fixture.remove() }
    let git = fixture.git
    func commit(_ name: String) async throws {
        fixture.write(name, name)
        try await git.commit(message: name, files: try await git.status().files)
    }
    try await commit("base")
    try await git.createBranch("other", from: nil)
    try await commit("theirs 1")
    try await commit("theirs 2")
    try await git.switchTo(try await fixture.branch("main"), locals: try await git.branches())
    try await commit("ours")

    let comparison = try await git.compare(with: "refs/heads/other")
    report.check(comparison.ahead == 1 && comparison.behind == 2, "compare counts both sides")
    report.check(
        try await git.log("HEAD..refs/heads/other").map(\.subject) == ["theirs 2", "theirs 1"],
        "commits this branch is missing"
    )
    report.check(
        try await git.log("refs/heads/other..HEAD").map(\.subject) == ["ours"],
        "commits only on this branch"
    )
}
