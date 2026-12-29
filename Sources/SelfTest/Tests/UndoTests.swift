import Foundation
import GitCore

func testUndoAndDiscard(_ report: Report, _ fixture: Fixture) async throws {
    let git = fixture.git
    try await git.run(["mv", "later.txt", "moved.txt"])
    try FileManager.default.removeItem(atPath: fixture.root + "/new.txt")
    let s = try await git.status()
    report.check(
        s.files.contains { $0.kind == .renamed && $0.oldPath == "later.txt" }
            && s.files.contains { $0.kind == .deleted },
        "rename and delete status"
    )
    try await git.commit(message: "rename+delete", files: s.files)
    let clean = try await git.status().files.isEmpty
    report.check(clean, "rename and delete commit cleanly")
    report.check(try await git.undoCommit() == "rename+delete", "undo returns message")
    report.check(try await git.status().files.count == 2, "undo keeps changes")
    fixture.write("junk.txt", "x")
    try await git.discard(try await git.status().files)
    let discarded = try await git.status().files.isEmpty
    report.check(
        discarded && fixture.read("later.txt") == "later\n" && fixture.read("moved.txt") == nil
            && fixture.read("junk.txt") == nil,
        "discard restores HEAD"
    )
}
