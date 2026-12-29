import Foundation
import GitCore

func testSideBySide(_ report: Report, _ fixture: Fixture) async throws {
    let split = FileDiff(parsing: Data("--- a\n+++ b\n@@ -1,3 +1,4 @@\n a\n-b\n+B\n+C\n d\n".utf8))
        .sideBySide
    report.check(
        split.map { [$0.left?.text, $0.right?.text] } == [
            [nil, nil], ["a", "a"], ["b", "B"], [nil, "C"], ["d", "d"],
        ],
        "side-by-side rows"
    )
    report.check(Set(split.map(\.id)).count == split.count, "side-by-side rows have unique ids")
}
