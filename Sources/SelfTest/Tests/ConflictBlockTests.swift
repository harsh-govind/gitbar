import Foundation
import GitCore

func testConflictBlocks(_ report: Report) async throws {
    let fixture = try await Fixture()
    defer { fixture.remove() }
    let git = fixture.git
    let base = (1...12).map { "row \($0)" }.joined(separator: "\r\n") + "\r\n"
    let file = "conflict.txt"
    func save(_ text: String, _ message: String) async throws {
        fixture.write(file, text)
        try await git.commit(message: message, files: try await git.status().files)
    }
    func edit(_ first: String, _ last: String) -> String {
        base.replacingOccurrences(of: "row 2\r", with: "\(first)\r")
            .replacingOccurrences(of: "row 11\r", with: "\(last)\r")
    }

    try await save(base, "conflict base")
    try await git.createBranch("blocks", from: nil)
    try await save(edit("their two", "their eleven"), "theirs")
    try await git.switchTo(try await fixture.branch("main"), locals: try await git.branches())
    try await save(edit("our two", "our eleven"), "ours")
    try await git.setConfig("merge.conflictStyle", "diff3")
    report.check(try await git.merge("blocks") == .conflicts, "two conflicts in one file")

    let shown = git.conflictFile(file)!
    let ids = shown.blocks.map(\.id)
    report.check(ids.count == 2 && shown.blocks[0].line == 2, "conflict blocks are found")
    report.check(
        shown.blocks[0].theirsLabel == "blocks" && shown.resolved(with: [:]) == shown.original,
        "unchosen conflicts stay untouched"
    )

    try await git.resolve(file, shown: shown, choices: [ids[0]: .both])
    let isOpen = try await git.status().files.contains { $0.kind == .conflicted }
    report.check(isOpen && git.conflictFile(file)?.blocks.count == 1, "conflicts save one by one")
    do {
        try await git.resolve(file, shown: shown, choices: [ids[1]: .ours])
        report.check(false, "a changed file is not overwritten")
    } catch { report.check(true, "a changed file is not overwritten") }

    let rest = git.conflictFile(file)!
    try await git.resolve(file, shown: rest, choices: [rest.blocks[0].id: .theirs])
    let expected = edit("our two\r\ntheir two", "their eleven")
    let isClosed = try await git.status().files.allSatisfy { $0.kind != .conflicted }
    report.check(isClosed && fixture.read(file) == expected, "choices keep line endings")
    report.check(try await git.continueOperation(.merge) == .done, "merge finishes after choosing")

    let broken = Data("<<<<<<< a\none\n=======\ntwo\n".utf8)
    report.check(ConflictFile(parsing: broken) == nil, "unfinished markers are left alone")
}
