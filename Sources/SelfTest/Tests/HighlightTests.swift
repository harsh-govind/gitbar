import Foundation
import GitCore

func testHighlighting(_ report: Report, _ fixture: Fixture) async throws {
    func spans(_ path: String, _ lines: String...) -> [[String]] {
        var carry = Language.Carry()
        let lang = Language(path: path)!
        return lines.map { t in
            lang.spans(t, &carry).map { "\($0.kind):" + String(Array(t)[$0.range]) }
        }
    }
    report.check(
        spans("a.ts", #"const x = "a//b" // note"#) == [
            ["keyword:const", #"string:"a//b""#, "comment:// note"]
        ],
        "strings and comments"
    )
    report.check(
        spans("a.js", "/* one", "two */ if (5)") == [
            ["comment:/* one"], ["comment:two */", "keyword:if", "number:5"],
        ],
        "comments over several lines"
    )
    report.check(
        spans("a.py", "it's a test # don't") == [["comment:# don't"]]
            || spans("a.py", "x = 'it' # y") == [["string:'it'", "comment:# y"]],
        "quotes in Python"
    )
    report.check(
        spans("a.swift", "let s = \"\"\"", "for x", "\"\"\"") == [
            ["keyword:let", "string:\"\"\""], ["string:for x"], ["string:\"\"\""],
        ],
        "strings over several lines"
    )
    report.check(
        spans("a.html", "<div class=\"a\">it's</div>") == [
            ["keyword:div", "string:\"a\"", "keyword:div"]
        ],
        "markup"
    )
    report.check(
        spans("a.js", "x = \"a\\") == [[]] && spans("a.js", "") == [[]],
        "unfinished text is safe"
    )
    report.check(Language(path: "notes.txt") == nil, "plain text stays plain")
}
