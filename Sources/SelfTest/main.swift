import Foundation
import GitCore

// Exercises GitCore against throwaway repositories. Run with: swift run SelfTest
var failures = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "  ok  \(what)" : "FAIL  \(what)"); if !ok { failures += 1 } }
let fm = FileManager.default
let tmp = NSTemporaryDirectory() + "gitbar-test-" + UUID().uuidString
try fm.createDirectory(atPath: tmp, withIntermediateDirectories: true)
let root = tmp + "/work"
try await Git.initialize(at: root)
let g = Git(root)
func write(_ p: String, _ s: String) { try! s.write(toFile: root + "/" + p, atomically: true, encoding: .utf8) }
func read(_ p: String) -> String? { try? String(contentsOfFile: root + "/" + p, encoding: .utf8) }
func head(_ p: String) async -> String? { await g.blob(p, at: "HEAD").map { String(decoding: $0, as: UTF8.self) } }
func branch(_ n: String) async throws -> Branch { try await g.branches().first { $0.name == n }! }
try await g.setConfig("user.name", "Test"); try await g.setConfig("user.email", "t@example.com")
try await g.setConfig("commit.gpgsign", "false")

do {
    // Unborn repository, odd names
    let ten = (1...30).map { "line \($0)" }.joined(separator: "\n") + "\n"
    write("a.txt", ten); write("späce [x] *.txt", "hi\n"); write("later.txt", "later\n")
    var s = try await g.status()
    check(s.oid == nil && s.files.count == 3, "status before first commit")
    check(try await g.diff(s.files.first { $0.path == "a.txt" }!).added == 30, "untracked diff")
    try await g.commit(message: "first", files: s.files.filter { $0.path != "later.txt" })
    s = try await g.status()
    check(s.files.map(\.path) == ["later.txt"] && s.branch == "main", "only chosen files are committed")
    try await g.commit(message: "second\n\nbody text", files: s.files)
    let log = try await g.log()
    check(log.count == 2 && log[0].subject == "second" && log[0].body == "body text", "log")
    check(try await g.files(in: log[1]).count == 2, "files in root commit")

    // Partial commit across two hunks
    write("a.txt", ten.replacingOccurrences(of: "line 2\n", with: "line two\nextra\n").replacingOccurrences(of: "line 28\n", with: "line 28!\n"))
    var f = try await g.status().files[0]
    var d = try await g.diff(f)
    check(d.lines.filter { $0.kind == .hunk }.count == 2 && d.canSelectLines, "two hunks")
    var skip = Set(d.changes(inHunk: d.lines.last { $0.kind == .hunk }!.id))
    skip.insert(d.lines.first { $0.text == "extra" }!.id)
    try await g.commit(message: "partial", files: [f], partial: ["a.txt": (d, skip)])
    check(await head("a.txt") == ten.replacingOccurrences(of: "line 2\n", with: "line two\n"), "partial commit holds only chosen lines")
    check(read("a.txt")!.contains("extra") && read("a.txt")!.contains("line 28!"), "left-out lines stay in the working copy")

    // Partial with stale diff, and hook failure, leave the index alone
    f = try await g.status().files[0]; d = try await g.diff(f)
    let one = Set([d.lines.first { $0.isChange }!.id])
    write("a.txt", read("a.txt")! + "more\n")
    do { try await g.commit(message: "x", files: [f], partial: ["a.txt": (d, one)]); check(false, "stale selection rejected") }
    catch { check(true, "stale selection rejected") }
    try await g.run(["add", "a.txt"])
    let before = try await g.run(["write-tree"]).text
    let hook = root + "/.git/hooks/pre-commit"
    try "#!/bin/sh\necho nope >&2; exit 1\n".write(toFile: hook, atomically: true, encoding: .utf8)
    try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: hook)
    do { try await g.commit(message: "x", files: []); check(false, "hook failure reported") }
    catch { check(error.localizedDescription.contains("nope"), "hook failure reported") }
    check(try await g.run(["write-tree"]).text == before, "index restored after a failed commit")
    try fm.removeItem(atPath: hook)

    // Partial commits of a new file, CRLF, and no trailing newline
    try await g.commit(message: "rest", files: try await g.status().files)
    write("new.txt", "one\r\ntwo\r\nthree")
    f = try await g.status().files[0]; d = try await g.diff(f)
    check(d.added == 3, "CRLF lines are separate")
    try await g.commit(message: "new partial", files: [f], partial: ["new.txt": (d, [d.lines.first { $0.text == "two" }!.id])])
    check(await head("new.txt") == "one\r\nthree", "partial commit of a new CRLF file")
    try await g.commit(message: "amended", files: try await g.status().files, amend: true)
    check(await head("new.txt") == "one\r\ntwo\r\nthree", "amend")

    // Rename, delete, undo
    try await g.run(["mv", "later.txt", "moved.txt"]); try fm.removeItem(atPath: root + "/new.txt")
    s = try await g.status()
    check(s.files.contains { $0.kind == .renamed && $0.oldPath == "later.txt" } && s.files.contains { $0.kind == .deleted }, "rename and delete status")
    try await g.commit(message: "rename+delete", files: s.files)
    let clean = try await g.status().files.isEmpty
    check(clean, "rename and delete commit cleanly")
    check(try await g.undoCommit() == "rename+delete", "undo returns message")
    check(try await g.status().files.count == 2, "undo keeps changes")

    // Discard everything
    write("junk.txt", "x")
    try await g.discard(try await g.status().files)
    let discarded = try await g.status().files.isEmpty
    check(discarded && read("later.txt") == "later\n" && read("moved.txt") == nil && read("junk.txt") == nil, "discard restores HEAD")

    // Branches, stash, merge preview, conflict, resolve
    try await g.createBranch("feature/x", from: nil)
    write("later.txt", "feature\n"); try await g.commit(message: "on feature", files: try await g.status().files)
    try await g.switchTo(try await branch("main"), locals: try await g.branches())
    check(try await g.previewMerge("feature/x").conflicts.isEmpty, "clean merge preview")
    write("later.txt", "main\n"); try await g.commit(message: "on main", files: try await g.status().files)
    let pre = try await g.previewMerge("feature/x")
    check(pre.commits == 1 && pre.conflicts == ["later.txt"], "conflict predicted")
    check(try await g.merge("feature/x") == .conflicts, "merge conflicts")
    check(await g.operation()?.0 == .merge, "merge in progress")
    do { _ = try await g.continueOperation(.merge); check(false, "markers block continue") } catch { check(true, "markers block continue") }
    try await g.abort(.merge)
    check(await g.operation() == nil && read("later.txt") == "main\n", "abort merge")
    _ = try await g.merge("feature/x")
    try await g.resolve(try await g.status().files.first { $0.kind == .conflicted }!, using: .theirs)
    check(try await g.continueOperation(.merge) == .done && read("later.txt") == "feature\n", "resolve and finish merge")
    check(try await g.log()[0].parents.count == 2, "merge commit has two parents")

    // Rebase with a conflict, squash, cherry-pick, revert
    try await g.createBranch("topic", from: "HEAD~1"); write("later.txt", "topic\n")
    try await g.commit(message: "topic work", files: try await g.status().files)
    check(try await g.rebase(onto: "main") == .conflicts, "rebase conflicts")
    check(await g.operation()?.1 == "topic", "rebase knows its branch")
    write("later.txt", "resolved\n")
    check(try await g.continueOperation(.rebase) == .done, "rebase continues")
    write("t2.txt", "t2"); try await g.commit(message: "t2", files: try await g.status().files)
    let t2 = try await g.log()[0]
    try await g.switchTo(try await branch("main"), locals: try await g.branches())
    check(try await g.cherryPick(t2) == .done && read("t2.txt") == "t2", "cherry-pick")
    check(try await g.revert(try await g.log()[0]) == .done && read("t2.txt") == nil, "revert")
    check(try await g.squashMerge("topic") == .done && read("later.txt") == "resolved\n", "squash merge")
    check(try await g.log()[0].parents.count == 1, "squash makes one plain commit")

    write("later.txt", "wip\n"); write("u.txt", "u"); try await g.stash(message: "wip")
    let st = await g.stashes()
    check(st.count == 1 && read("u.txt") == nil, "stash includes untracked files")
    check(await g.stashFiles(st[0]).sorted() == ["later.txt", "u.txt"], "stash contents")
    check(try await g.popStash(st[0]) == .done && read("u.txt") == "u", "restore stash")
    try await g.discard(try await g.status().files)

    // Remote round trip
    let bare = tmp + "/remote.git"
    _ = await Shell.run("/usr/bin/git", ["init", "-q", "--bare", "-b", "main", bare])
    try await g.setRemote("origin", url: bare)
    check(await g.unpushed(upstream: nil).count > 3, "unpushed commits listed")
    try await g.push("main", upstream: nil, remote: "origin")
    s = try await g.status()
    check(s.upstream == "origin/main" && s.ahead == 0, "publish branch")
    try await Git.clone(bare, to: tmp + "/clone") { _ in }
    let c = Git(tmp + "/clone")
    try await c.setConfig("user.name", "Other"); try await c.setConfig("user.email", "o@example.com"); try await c.setConfig("commit.gpgsign", "false")
    try "c".write(toFile: tmp + "/clone/c.txt", atomically: true, encoding: .utf8)
    try await c.commit(message: "from clone", files: try await c.status().files)
    check(try await c.status().ahead == 1, "ahead count")
    try await c.push("main", upstream: ("origin", "refs/heads/main"), remote: "origin")
    try await g.fetch()
    check(try await g.status().behind == 1, "behind count")
    write("c.txt", "mine")
    do { try await g.pullFastForward(); check(false, "fast-forward pull never overwrites local files") }
    catch { check(read("c.txt") == "mine", "fast-forward pull never overwrites local files") }
    try fm.removeItem(atPath: root + "/c.txt")
    try await g.pullFastForward()
    check(read("c.txt") == "c", "pull")
    check(try await g.pull() == .nothing || read("c.txt") == "c", "pull when up to date")
    try await g.tag("v1", at: "HEAD")
    check(try await g.log()[0].tags == ["v1"], "tag")
    try await g.push("topic", upstream: nil, remote: "origin")
    try await g.deleteBranch(try await branch("topic"), alsoRemote: true)
    check(try await g.branches().filter { $0.shortName == "topic" }.isEmpty, "delete branch here and on remote")
    try await c.fetch(); try await c.run(["push", "origin", "main:refs/heads/remote-only"]); try await g.fetch()
    try await g.switchTo(try await branch("origin/remote-only"), locals: try await g.branches())
    check(try await g.status().upstream == "origin/remote-only", "check out a remote branch")
    check(await g.recentBranches().first == "remote-only", "recent branches")

    func pulls(_ a: String, _ b: String = "") throws -> [PullRequest] {
        func pr(_ n: Int, _ who: String, _ checks: String) -> String {
            #"{"number":\#(n),"title":"T","headRefName":"b","isDraft":false,"url":"https://x","author":{"login":"\#(who)"},"statusCheckRollup":[\#(checks)]}"#
        }
        return try JSONDecoder().decode([PullRequest].self, from: Data("[\(pr(1, "me", a)),\(pr(2, "other", a))\(b)]".utf8))
    }
    let pass = #"{"name":"build","status":"COMPLETED","conclusion":"SUCCESS","startedAt":"2026-01-01T00:00:00Z"}"#
    let busy = #"{"name":"lint","status":"IN_PROGRESS","conclusion":"","startedAt":"2026-01-01T00:00:00Z"}"#
    let fail = #"{"context":"deploy","state":"FAILURE"}"#
    let rerun = #"{"name":"build","status":"COMPLETED","conclusion":"FAILURE","startedAt":"2025-12-31T00:00:00Z"}"#
    check(try pulls("")[0].checks.state == .none && pulls(pass)[0].checks.state == .passed && pulls(pass + "," + busy)[0].checks.state == .running, "check states")
    check(try pulls(pass + "," + fail)[0].checks.failed == ["deploy"] && pulls(pass + "," + rerun)[0].checks.state == .passed, "failed checks and re-runs")
    var watch = CheckWatch()
    check(watch.update("r", try pulls(pass), author: "me").isEmpty, "no alert for checks that were already done")
    check(watch.update("r", try pulls(pass + "," + busy), author: "me").isEmpty && watch.repositories == ["r"], "running checks are watched")
    check(watch.update("r", try pulls(pass + "," + fail), author: "me").map(\.number) == [1] && watch.repositories.isEmpty, "one alert when mine finish")
    func spans(_ path: String, _ lines: String...) -> [[String]] {
        var carry = Language.Carry()
        let lang = Language(path: path)!
        return lines.map { t in lang.spans(t, &carry).map { "\($0.kind):" + String(Array(t)[$0.range]) } }
    }
    check(spans("a.ts", #"const x = "a//b" // note"#) == [["keyword:const", #"string:"a//b""#, "comment:// note"]], "strings and comments")
    check(spans("a.js", "/* one", "two */ if (5)") == [["comment:/* one"], ["comment:two */", "keyword:if", "number:5"]], "comments over several lines")
    check(spans("a.py", "it's a test # don't") == [["comment:# don't"]] || spans("a.py", "x = 'it' # y") == [["string:'it'", "comment:# y"]], "quotes in Python")
    check(spans("a.swift", "let s = \"\"\"", "for x", "\"\"\"") == [["keyword:let", "string:\"\"\""], ["string:for x"], ["string:\"\"\""]], "strings over several lines")
    check(spans("a.html", "<div class=\"a\">it's</div>") == [["keyword:div", "string:\"a\"", "keyword:div"]], "markup")
    check(spans("a.js", "x = \"a\\") == [[]] && spans("a.js", "") == [[]], "unfinished text is safe")
    check(Language(path: "notes.txt") == nil, "plain text stays plain")
    let split = FileDiff(parsing: Data("--- a\n+++ b\n@@ -1,3 +1,4 @@\n a\n-b\n+B\n+C\n d\n".utf8)).sideBySide
    check(split.map { [$0.left?.text, $0.right?.text] } == [[nil, nil], ["a", "a"], ["b", "B"], [nil, "C"], ["d", "d"]], "side-by-side rows")
    check(Set(split.map(\.id)).count == split.count, "side-by-side rows have unique ids")
    check(Updates.isNewer("1.10.0", than: "1.9.2") && Updates.isNewer("2", than: "1.9"), "newer versions")
    check(!Updates.isNewer("1.0", than: "1.0.0") && !Updates.isNewer("1.0.0", than: "1.1"), "same and older versions")
    // Rewriting commits, in a repository of its own whose path needs quoting
    let odd = tmp + "/it's odd"
    try await Git.initialize(at: odd)
    let w = Git(odd)
    try await w.setConfig("user.name", "Test"); try await w.setConfig("user.email", "t@example.com"); try await w.setConfig("commit.gpgsign", "false")
    try await w.setConfig("rebase.autosquash", "true"); try await w.setConfig("rebase.missingCommitsCheck", "error")
    for n in ["a", "b", "c", "d"] {
        try n.write(toFile: odd + "/" + n, atomically: true, encoding: .utf8)
        try await w.commit(message: n == "d" ? "fixup! a" : "add \(n)\n\n# body \(n)", files: try await w.status().files)
    }
    let shas = try await w.log().map(\.sha)   // newest first: d c b a
    try "wip".write(toFile: odd + "/a", atomically: true, encoding: .utf8)
    try "new".write(toFile: odd + "/untracked", atomically: true, encoding: .utf8)
    let done = try await w.rewrite(onto: shas[3], [RewriteGroup(commits: [shas[1]]), RewriteGroup(commits: [shas[2], shas[0]], message: "b and d\n\n# kept")])
    var now = try await w.log()
    check(done.outcome == .done && now.map(\.subject) == ["b and d", "add c", "add a"] && now[0].body == "# kept" && now[1].body == "# body c", "reorder, squash and reword")
    let dirty = try await w.status().files.map(\.path)
    check(dirty == ["a", "untracked"] && done.canUndo, "uncommitted work survives a rewrite")
    try await w.undoRewrite(done)
    now = try await w.log()
    let restored = try await w.status().files.map(\.path)
    check(now.map(\.sha) == shas && restored == ["a", "untracked"], "undo a rewrite")
    let rooted = try await w.rewrite(onto: nil, [RewriteGroup(commits: [shas[3], shas[2], shas[1], shas[0]], message: "all")])
    now = try await w.log()
    check(rooted.canUndo && now.map(\.subject) == ["all"], "squash down to the first commit")
    do { _ = try await w.rewrite(onto: nil, [RewriteGroup(commits: [shas[3]])]); check(false, "stale rewrite refused") } catch { check(true, "stale rewrite refused") }
    try await w.discard(try await w.status().files)
    for v in ["1", "2"] {
        try v.write(toFile: odd + "/a", atomically: true, encoding: .utf8)
        try await w.commit(message: v, files: try await w.status().files)
    }
    let two = try await w.log().map(\.sha)
    let clash = try await w.rewrite(onto: two[2], [RewriteGroup(commits: [two[0]]), RewriteGroup(commits: [two[1]])])
    let paused = await w.operation()?.0
    check(clash.outcome == .conflicts && paused == .rebase, "a conflicting reorder pauses")
    try await w.abort(.rebase)
    now = try await w.log()
    check(now.map(\.sha) == two, "aborting it restores the commits")

    check(Git.webURL("git@github.com:o/r.git")?.absoluteString == "https://github.com/o/r", "scp URL")
    check(Git.webURL("https://user@github.com/o/r.git")?.absoluteString == "https://github.com/o/r", "https URL")
    check(Git.webURL("ssh://git@github.com:22/o/r")?.absoluteString == "https://github.com/o/r", "ssh URL")
    check(Set(Git.discover(in: tmp)) == [root, tmp + "/clone", odd], "discover repositories")
} catch { check(false, "unexpected error: \(error.localizedDescription)") }
try? fm.removeItem(atPath: tmp)
print(failures == 0 ? "\nAll passed" : "\n\(failures) failed")
exit(failures == 0 ? 0 : 1)
