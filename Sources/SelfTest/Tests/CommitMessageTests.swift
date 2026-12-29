import Foundation
import GitCore

func testCommitMessages(_ report: Report) async throws {
    let ada = CoAuthor(name: "Ada L", email: "ada@example.com")!
    let bob = CoAuthor(name: "Bob", email: "bob@example.com")!
    let full = CommitMessage(summary: "Title", details: "Body\n\nMore", coAuthors: [ada, bob])
    report.check(CommitMessage(parsing: full.text) == full, "co-authors survive a round trip")
    report.check(CommitMessage(summary: "Title").text == "Title", "plain message stays plain")
    report.check(
        CommitMessage(summary: "T", details: "Signed-off-by: C <c@x.y>", coAuthors: [ada]).text
            == "T\n\nSigned-off-by: C <c@x.y>\nCo-authored-by: Ada L <ada@example.com>",
        "trailers stay in one block"
    )
    let first = CommitMessage(summary: "One", details: "a", coAuthors: [ada])
    let second = CommitMessage(summary: "Two", coAuthors: [ada, bob])
    let combined = first.absorbing([second])
    report.check(
        CommitMessage(parsing: combined.text)
            == CommitMessage(summary: "One", details: "a\n\nTwo", coAuthors: [ada, bob]),
        "squashing keeps every co-author"
    )
    let isRefused =
        CoAuthor(name: "A <b>", email: "a@b.c") == nil && CoAuthor(name: "A", email: "nope") == nil
    report.check(isRefused, "invalid co-authors are refused")

    let fixture = try await Fixture()
    defer { fixture.remove() }
    let git = fixture.git
    fixture.write("a", "a")
    try await git.commit(message: full.text, files: try await git.status().files)
    let trailers = try await git.run(["log", "-1", "--format=%(trailers:key=Co-authored-by)"]).text
    report.check(trailers.contains("Ada L") && trailers.contains("Bob"), "git reads co-authors")
    let commit = try await git.log()[0]
    report.check(
        CommitMessage(summary: commit.subject, body: commit.body) == full,
        "amending finds the co-authors"
    )
    try await git.run([
        "commit", "--allow-empty", "-m", "x", "--author", "Cleo <cleo@example.com>",
    ])
    report.check(
        await git.contributors(limit: 5).map(\.name) == ["Cleo"],
        "contributors without me"
    )
}
