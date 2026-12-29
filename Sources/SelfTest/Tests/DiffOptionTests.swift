import Foundation
import GitCore

func testDiffOptions(_ report: Report) async throws {
    let fixture = try await Fixture()
    defer { fixture.remove() }
    let git = fixture.git
    fixture.write("code.txt", "if a {\nb\n}\nend\n")
    try await git.commit(message: "base", files: try await git.status().files)
    fixture.write("code.txt", "if a {\n    b\n}\nfinish\n")

    let file = try await git.status().files[0]
    let hidden = DiffOptions(ignoresWhitespace: true)
    report.check(try await git.diff(file).added == 2, "whitespace changes show by default")
    report.check(
        try await git.diff(file, options: hidden).lines.filter(\.isChange).map(\.text)
            == ["end", "finish"],
        "whitespace changes can be hidden"
    )
    try await testContext(report, fixture)
    fixture.write("code.txt", "if a {\n    b\n}\nfinish\n")
    try await git.commit(message: "change", files: [file])
    let commit = try await git.log()[0]
    report.check(
        try await git.diff(file, in: CommitSpan(commit), options: hidden).added == 1,
        "whitespace changes can be hidden in history"
    )
}
