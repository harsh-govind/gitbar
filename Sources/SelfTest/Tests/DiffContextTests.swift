import Foundation
import GitCore

func testContext(_ report: Report, _ fixture: Fixture) async throws {
    let git = fixture.git
    let rows = (1...60).map { $0 % 20 == 0 ? "same" : "row \($0)" }
    func text(_ rows: [String]) -> String { rows.joined(separator: "\n") + "\n" }
    fixture.write("long.txt", text(rows))
    let created = try await git.status().files.first { $0.path == "long.txt" }!
    try await git.commit(message: "long", files: [created])
    fixture.write("long.txt", text(rows.map { $0 == "same" ? "changed" : $0 }))
    let file = try await git.status().files.first { $0.path == "long.txt" }!

    let short = try await git.diff(file)
    let full = try await git.diff(file, options: DiffOptions(context: 1_000_000))
    let hunks = short.lines.filter { $0.kind == .hunk }
    report.check(
        hunks.count == 3 && full.lines.filter { $0.kind == .hunk }.count == 1,
        "more context"
    )
    report.check(full.showsWholeFile && !short.showsWholeFile, "whole file is recognized")
    report.check(
        full.change(at: short.changeIndex(inHunk: hunks[1].id)!)
            == full.lines.filter(\.isChange)[2].id,
        "expanding keeps your place"
    )

    let skipped = Set(short.changes(inHunk: hunks[1].id))
    let carried = full.carry(skipped, from: short)
    report.check(
        carried == Set(full.lines.filter(\.isChange)[2...3].map(\.id)),
        "identical lines keep their own selection"
    )
    try await git.commit(message: "picked", files: [file], partial: ["long.txt": (full, carried)])
    let expected = rows.enumerated().map { $1 == "same" && $0 != 39 ? "changed" : $1 }
    report.check(
        await fixture.head("long.txt") == text(expected),
        "partial commit with more context"
    )
    try await git.discard(try await git.status().files.filter { $0.path == "long.txt" })
}
