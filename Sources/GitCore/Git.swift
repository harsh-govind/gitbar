import Foundation

/// Everything the app does to a repository, through the system `git`.
public struct Git: Sendable {
    public let root: String
    public init(_ root: String) { self.root = root }

    // MARK: Running

    static let exe = "/usr/bin/git"

    static func env() -> [String: String] {
        ["GIT_TERMINAL_PROMPT": "0", "GIT_OPTIONAL_LOCKS": "0", "GIT_EDITOR": "true", "GIT_SEQUENCE_EDITOR": "true",
         "GIT_MERGE_AUTOEDIT": "no", "LC_ALL": "en_US.UTF-8", "GH_PROMPT_DISABLED": "1"]
    }

    /// Lets git fall back to the GitHub CLI's login when the keychain has no credentials.
    static func authArgs() -> [String] {
        guard let gh = Shell.which("gh") else { return [] }
        return ["-c", "credential.https://github.com.helper=!'\(gh)' auth git-credential"]
    }

    static func exec(_ args: [String], cwd: String?, stdin: Data? = nil,
                     onProgress: (@Sendable (String) -> Void)? = nil) async -> ProcResult {
        await Shell.run(exe, args, cwd: cwd, env: env(), stdin: stdin, onProgress: onProgress)
    }

    static func failure(_ r: ProcResult) -> GitError {
        let e = r.err.trimmingCharacters(in: .whitespacesAndNewlines)
        let o = r.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return GitError(e.isEmpty ? (o.isEmpty ? "git exited with code \(r.status)" : o) : (o.isEmpty ? e : e + "\n" + o))
    }

    @discardableResult
    public func run(_ args: [String], stdin: Data? = nil, ok: Set<Int32> = [0],
                    onProgress: (@Sendable (String) -> Void)? = nil) async throws -> ProcResult {
        let r = await Self.exec(args, cwd: root, stdin: stdin, onProgress: onProgress)
        guard ok.contains(r.status) else { throw Self.failure(r) }
        return r
    }

    /// For commands given file names, so `*` or `[` in a name isn't a pattern. Not set for every
    /// command: `git stash` and hooks rely on pathspec magic.
    static let literal = ["--literal-pathspecs"]

    func line(_ args: [String]) async -> String? {
        let r = await Self.exec(args, cwd: root)
        let t = r.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return r.status == 0 && !t.isEmpty ? t : nil
    }

    // MARK: Finding and creating repositories

    public static func topLevel(of path: String) async -> String? {
        let r = await exec(["rev-parse", "--show-toplevel"], cwd: path)
        let t = r.text.trimmingCharacters(in: .newlines)
        return r.status == 0 && !t.isEmpty ? t : nil
    }

    /// Repositories directly inside a folder, looking two levels down.
    public static func discover(in path: String, depth: Int = 2) -> [String] {
        let fm = FileManager.default
        var found: [String] = []
        for name in ((try? fm.contentsOfDirectory(atPath: path)) ?? []).sorted() where !name.hasPrefix(".") && name != "node_modules" {
            let p = path + "/" + name
            var dir: ObjCBool = false
            guard fm.fileExists(atPath: p, isDirectory: &dir), dir.boolValue else { continue }
            if fm.fileExists(atPath: p + "/.git") { found.append(p) }
            else if depth > 1 { found += discover(in: p, depth: depth - 1) }
        }
        return found
    }

    public static func initialize(at path: String) async throws {
        try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)
        let r = await exec(["-c", "init.defaultBranch=main", "init"], cwd: path)
        if r.status != 0 { throw failure(r) }
    }

    public static func clone(_ url: String, to dest: String, onProgress: @escaping @Sendable (String) -> Void) async throws {
        let r = await exec(authArgs() + ["clone", "--progress", "--recurse-submodules", "--", url, dest], cwd: nil, onProgress: onProgress)
        if r.status != 0 { throw failure(r) }
    }

    // MARK: Status

    public func status() async throws -> Status {
        let r = try await run(["status", "--porcelain=v2", "-z", "--branch", "--untracked-files=all"])
        return Self.parseStatus(r.out)
    }

    static func parseStatus(_ data: Data) -> Status {
        var s = Status()
        var byPath: [String: Int] = [:]
        var hasAB = false
        var it = data.split(separator: 0).map { String(decoding: $0, as: UTF8.self) }.makeIterator()
        func put(_ f: FileChange) {
            if let i = byPath[f.path] {
                // Removed from the index but still on disk: compared with HEAD it's a modification.
                s.files[i].kind = .modified; s.files[i].untracked = false
            } else { byPath[f.path] = s.files.count; s.files.append(f) }
        }
        while let rec = it.next() {
            if rec.hasPrefix("# ") {
                let p = rec.split(separator: " ", maxSplits: 2).map(String.init)
                guard p.count == 3 else { continue }
                switch p[1] {
                case "branch.oid": s.oid = p[2] == "(initial)" ? nil : p[2]
                case "branch.head": s.branch = p[2] == "(detached)" ? nil : p[2]
                case "branch.upstream": s.upstream = p[2]
                case "branch.ab":
                    hasAB = true
                    let ab = p[2].split(separator: " ")
                    s.ahead = Int(ab[0].dropFirst()) ?? 0
                    s.behind = Int(ab[1].dropFirst()) ?? 0
                default: break
                }
                continue
            }
            switch rec.first {
            case "?":
                put(FileChange(path: String(rec.dropFirst(2)), kind: .added, untracked: true))
            case "1":
                let p = rec.split(separator: " ", maxSplits: 8).map(String.init)
                guard p.count == 9 else { continue }
                let x = p[1].first!, y = p[1].last!
                if x == "A" && y == "D" { continue }
                var f = FileChange(path: p[8], kind: y == "D" || x == "D" ? .deleted : (x == "A" || y == "A" ? .added : .modified))
                f.submodule = p[2].hasPrefix("S")
                put(f)
            case "2":
                let p = rec.split(separator: " ", maxSplits: 9).map(String.init)
                let old = it.next()
                guard p.count == 10 else { continue }
                if p[1].last == "D" {
                    if let old { put(FileChange(path: old, kind: .deleted)) }
                } else if p[8].hasPrefix("C") {
                    put(FileChange(path: p[9], kind: .added))
                } else {
                    put(FileChange(path: p[9], oldPath: old, kind: .renamed))
                }
            case "u":
                let p = rec.split(separator: " ", maxSplits: 10).map(String.init)
                guard p.count == 11 else { continue }
                var f = FileChange(path: p[10], kind: .conflicted)
                f.conflict = p[1]
                put(f)
            default: break
            }
        }
        if !hasAB { s.upstream = nil }
        s.files.sort { $0.path.localizedStandardCompare($1.path) == .orderedAscending }
        return s
    }

    public func gitDir() async -> String { await line(["rev-parse", "--absolute-git-dir"]) ?? root + "/.git" }

    /// Unfinished merge, rebase, cherry-pick or revert, plus the branch being rebased.
    public func operation() async -> (GitOperation, String?)? {
        let d = await gitDir()
        let fm = FileManager.default
        for dir in ["rebase-merge", "rebase-apply"] where fm.fileExists(atPath: "\(d)/\(dir)") {
            let head = (try? String(contentsOfFile: "\(d)/\(dir)/head-name", encoding: .utf8))?
                .trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "refs/heads/", with: "")
            return (.rebase, head)
        }
        if fm.fileExists(atPath: d + "/MERGE_HEAD") { return (.merge, nil) }
        if fm.fileExists(atPath: d + "/CHERRY_PICK_HEAD") { return (.cherryPick, nil) }
        if fm.fileExists(atPath: d + "/REVERT_HEAD") { return (.revert, nil) }
        return nil
    }

    // MARK: Diffs

    static let diffFlags = ["diff", "--no-ext-diff", "--no-color", "--src-prefix=a/", "--dst-prefix=b/", "-M"]

    func emptyTree() async -> String { await line(["hash-object", "-t", "tree", "/dev/null"]) ?? "4b825dc642cb6eb9a060e54bf8d69288fbee4904" }

    func headOrEmpty() async -> String {
        if await line(["rev-parse", "--verify", "-q", "HEAD"]) != nil { return "HEAD" }
        return await emptyTree()
    }

    public func diff(_ f: FileChange) async throws -> FileDiff {
        let r: ProcResult
        if f.untracked {
            guard !f.path.hasSuffix("/") else { return FileDiff() }   // nested repository
            r = try await run(Self.literal + Self.diffFlags + ["--no-index", "--", "/dev/null", f.path], ok: [0, 1])
        } else {
            r = try await run(Self.literal + Self.diffFlags + [await headOrEmpty(), "--"] + [f.oldPath, f.path].compactMap { $0 })
        }
        return FileDiff(parsing: r.out)
    }

    func base(of c: Commit) async -> String {
        if let p = c.parents.first { return p }
        return await emptyTree()
    }

    public func files(in c: Commit) async throws -> [FileChange] {
        let r = try await run(["diff", "--name-status", "-z", "-M", await base(of: c), c.sha])
        var it = r.out.split(separator: 0).map { String(decoding: $0, as: UTF8.self) }.makeIterator()
        var files: [FileChange] = []
        while let code = it.next(), let path = it.next() {
            switch code.first {
            case "R": files.append(FileChange(path: it.next() ?? path, oldPath: path, kind: .renamed))
            case "C": files.append(FileChange(path: it.next() ?? path, kind: .added))
            case "A": files.append(FileChange(path: path, kind: .added))
            case "D": files.append(FileChange(path: path, kind: .deleted))
            default: files.append(FileChange(path: path, kind: .modified))
            }
        }
        return files
    }

    public func diff(_ f: FileChange, in c: Commit) async throws -> FileDiff {
        let r = try await run(Self.literal + Self.diffFlags + [await base(of: c), c.sha, "--"] + [f.oldPath, f.path].compactMap { $0 })
        return FileDiff(parsing: r.out)
    }

    /// File contents at a revision, or nil when it doesn't exist there.
    public func blob(_ path: String, at rev: String) async -> Data? {
        let r = await Self.exec(["cat-file", "blob", "\(rev):\(path)"], cwd: root)
        return r.status == 0 ? r.out : nil
    }

    // MARK: Committing

    /// Commits exactly `files`; `partial` gives, per path, the diff that was shown and the lines left out of it.
    /// The index is put back as it was if anything fails, for example a pre-commit hook.
    public func commit(message: String, files: [FileChange], partial: [String: (FileDiff, Set<Int>)] = [:], amend: Bool = false) async throws {
        let index = await gitDir() + "/index"
        let backup = index + ".gitbar-backup"
        let fm = FileManager.default
        try? fm.removeItem(atPath: backup)
        let hadIndex = fm.fileExists(atPath: index)
        if hadIndex { try fm.copyItem(atPath: index, toPath: backup) }
        defer { try? fm.removeItem(atPath: backup) }
        do {
            var patches: [Data] = []
            var whole: [String] = []
            for f in files {
                if let (shown, excluded) = partial[f.path], !excluded.isEmpty {
                    guard try await diff(f) == shown else {
                        throw GitError("\(f.path) changed after you picked lines in it. Check the selection and commit again.")
                    }
                    patches.append(shown.patch(excluding: excluded))
                } else { whole += [f.oldPath, f.path].compactMap { $0 } }
            }
            try await run(["reset", "-q"])
            if !whole.isEmpty { try await stage(whole) }
            for p in patches { try await run(["apply", "--cached", "--whitespace=nowarn", "-"], stdin: p) }
            try await run(["commit", "-F", "-"] + (amend ? ["--amend", "--allow-empty"] : []), stdin: Data(message.utf8))
        } catch {
            if hadIndex, fm.fileExists(atPath: backup) {
                _ = try? fm.replaceItemAt(URL(fileURLWithPath: index), withItemAt: URL(fileURLWithPath: backup))
            } else if !hadIndex { try? fm.removeItem(atPath: index) }
            throw error
        }
    }

    func stage(_ paths: [String]) async throws {
        let list = paths.map { $0.hasSuffix("/") ? String($0.dropLast()) : $0 }.joined(separator: "\0") + "\0"
        try await run(["update-index", "--add", "--remove", "--replace", "-z", "--stdin"], stdin: Data(list.utf8))
    }

    /// Undoes the last commit, keeping its changes. Returns its message.
    public func undoCommit() async throws -> String {
        let msg = try await run(["log", "-1", "--format=%B"]).text.trimmingCharacters(in: .whitespacesAndNewlines)
        if await line(["rev-parse", "--verify", "-q", "HEAD~1"]) != nil { try await run(["reset", "--soft", "HEAD~1"]) }
        else { try await run(["update-ref", "-d", "HEAD"]) }
        return msg
    }

    /// Reverts files to HEAD. Current versions go to the Trash first.
    public func discard(_ files: [FileChange]) async throws {
        let fm = FileManager.default
        let unborn = await line(["rev-parse", "--verify", "-q", "HEAD"]) == nil
        for f in files where !f.submodule {
            let p = root + "/" + f.path
            if (try? fm.attributesOfItem(atPath: p)) != nil {
                try fm.trashItem(at: URL(fileURLWithPath: p), resultingItemURL: nil)
            }
        }
        func paths(_ x: [String]) -> Data { Data((x.joined(separator: "\0") + "\0").utf8) }
        let fromFile = ["--pathspec-from-file=-", "--pathspec-file-nul"]
        let tracked = files.filter { !$0.untracked }
        let all = tracked.flatMap { [$0.oldPath, $0.path].compactMap { $0 } }
        if !all.isEmpty {
            try await run(Self.literal + (unborn ? ["rm", "-q", "--cached", "-f", "--ignore-unmatch"] : ["reset", "-q"]) + fromFile, stdin: paths(all))
        }
        let restore = tracked.filter { $0.kind != .added && !$0.submodule }.map { $0.oldPath ?? $0.path }
        if !restore.isEmpty { try await run(Self.literal + ["checkout", "HEAD"] + fromFile, stdin: paths(restore)) }
        for f in files where f.submodule && f.kind != .added {
            try await run(Self.literal + ["submodule", "update", "--init", "--force", "--", f.path])
        }
    }

    public func ignore(_ pattern: String) throws {
        let p = root + "/.gitignore"
        var s = FileManager.default.fileExists(atPath: p) ? try String(contentsOfFile: p, encoding: .utf8) : ""
        if !s.isEmpty && !s.hasSuffix("\n") { s += "\n" }
        try (s + pattern + "\n").write(toFile: p, atomically: true, encoding: .utf8)
    }

    // MARK: Branches

    public func branches() async throws -> [Branch] {
        let f = ["%(refname)", "%(HEAD)", "%(upstream:short)", "%(upstream:remotename)", "%(upstream:remoteref)", "%(committerdate:unix)", "%(symref)", "%(contents:subject)"]
        let r = try await run(["for-each-ref", "--sort=-committerdate", "--format=" + f.joined(separator: "%1f"), "refs/heads", "refs/remotes"])
        return r.text.split(separator: "\n").compactMap { row in
            let c = row.split(separator: "\u{1f}", maxSplits: 7, omittingEmptySubsequences: false).map(String.init)
            guard c.count == 8, c[6].isEmpty else { return nil }
            let remote = c[0].hasPrefix("refs/remotes/")
            return Branch(ref: c[0], name: String(c[0].dropFirst(remote ? 13 : 11)), isRemote: remote, isHead: c[1] == "*",
                          upstream: c[2].isEmpty ? nil : c[2], upstreamRemote: c[3].isEmpty ? nil : c[3],
                          upstreamRef: c[4].isEmpty ? nil : c[4], date: Date(timeIntervalSince1970: Double(c[5]) ?? 0), subject: c[7])
        }
    }

    public func defaultBranch(_ all: [Branch]) async -> String? {
        if let s = await line(["symbolic-ref", "-q", "refs/remotes/origin/HEAD"]) { return s.replacingOccurrences(of: "refs/remotes/origin/", with: "") }
        let names = Set(all.map(\.shortName))
        return ["main", "master", "develop", "trunk"].first(where: names.contains)
    }

    public func recentBranches() async -> [String] {
        let t = await Self.exec(["reflog", "-n", "300", "--format=%gs", "HEAD", "--"], cwd: root).text
        var seen: [String] = []
        for l in t.split(separator: "\n") where l.hasPrefix("checkout: moving from ") {
            guard let to = l.components(separatedBy: " to ").last, !seen.contains(to) else { continue }
            seen.append(to)
        }
        return seen
    }

    public func switchTo(_ b: Branch, locals: [Branch]) async throws {
        if b.isRemote, !locals.contains(where: { !$0.isRemote && $0.name == b.shortName }) {
            try await run(["switch", "--track", "-c", b.shortName, b.name])
        } else { try await run(["switch", b.shortName]) }
    }

    public func createBranch(_ name: String, from: String?, checkout: Bool = true) async throws {
        try await run(["check-ref-format", "--branch", name])
        try await run((checkout ? ["switch", "--no-track", "-c", name] : ["branch", "--no-track", name]) + (from.map { [$0] } ?? []))
    }

    public func renameBranch(_ old: String, to new: String) async throws { try await run(["branch", "-m", "--", old, new]) }

    public func deleteBranch(_ b: Branch, alsoRemote: Bool) async throws {
        if b.isRemote {
            try await run(Self.authArgs() + ["push", b.remote ?? "origin", "--delete", "refs/heads/" + b.shortName])
            return
        }
        // Remote first: if that fails the local branch is still there to retry from.
        if alsoRemote, let r = b.upstreamRemote, let ref = b.upstreamRef { try await run(Self.authArgs() + ["push", r, "--delete", ref]) }
        try await run(["branch", "-D", "--", b.name])
    }

    public func isMerged(_ ref: String) async -> Bool {
        await Self.exec(["merge-base", "--is-ancestor", ref, "HEAD"], cwd: root).status == 0
    }

    // MARK: Merge, rebase, cherry-pick, revert

    func outcome(_ args: [String]) async throws -> Outcome {
        let r = await Self.exec(args, cwd: root)
        if r.status == 0 { return r.text.contains("Already up to date") || r.text.contains("is up to date") ? .nothing : .done }
        if try await status().files.contains(where: { $0.kind == .conflicted }) { return .conflicts }
        throw Self.failure(r)
    }

    public func merge(_ ref: String) async throws -> Outcome { try await outcome(["merge", "--no-edit", ref]) }

    public func squashMerge(_ ref: String) async throws -> Outcome {
        let o = try await outcome(["merge", "--squash", ref])
        guard o == .done else { return o }
        if await Self.exec(["diff", "--cached", "--quiet"], cwd: root).status == 0 { return .nothing }
        try await run(["commit", "--no-edit"])
        return .done
    }

    public func rebase(onto ref: String) async throws -> Outcome { try await outcome(["rebase", ref]) }
    public func cherryPick(_ c: Commit) async throws -> Outcome {
        try await outcome(["cherry-pick"] + (c.parents.count > 1 ? ["-m", "1"] : []) + [c.sha])
    }
    public func revert(_ c: Commit) async throws -> Outcome {
        try await outcome(["revert", "--no-edit"] + (c.parents.count > 1 ? ["-m", "1"] : []) + [c.sha])
    }

    public func previewMerge(_ ref: String) async throws -> MergePreview {
        let n = Int(try await run(["rev-list", "--count", "HEAD..\(ref)", "--"]).text.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        guard n > 0 else { return MergePreview(commits: 0, conflicts: []) }
        let r = try await run(["merge-tree", "--write-tree", "--name-only", "--no-messages", "-z", "HEAD", ref], ok: [0, 1])
        let names = r.out.split(separator: 0).dropFirst().map { String(decoding: $0, as: UTF8.self) }
        return MergePreview(commits: n, conflicts: r.status == 1 ? Array(names) : [])
    }

    public func hasMarkers(_ path: String) -> Bool {
        guard let d = FileManager.default.contents(atPath: root + "/" + path) else { return false }
        return d.starts(with: Data("<<<<<<< ".utf8)) || d.range(of: Data("\n<<<<<<< ".utf8)) != nil
    }

    public func resolve(_ f: FileChange, using side: Side) async throws {
        let gone: Set<String> = side == .ours ? ["DU", "DD", "UA"] : ["UD", "DD", "AU"]
        if gone.contains(f.conflict) { try await run(Self.literal + ["rm", "-q", "-f", "--", f.path]) }
        else {
            try await run(Self.literal + ["checkout", side == .ours ? "--ours" : "--theirs", "--", f.path])
            try await run(Self.literal + ["add", "-f", "--", f.path])
        }
    }

    public func markResolved(_ paths: [String]) async throws { try await stage(paths) }

    public func continueOperation(_ op: GitOperation) async throws -> Outcome {
        let conflicted = try await status().files.filter { $0.kind == .conflicted }.map(\.path)
        if let bad = conflicted.first(where: hasMarkers) { throw GitError("\(bad) still has conflict markers.") }
        if !conflicted.isEmpty { try await stage(conflicted) }
        if op == .merge { try await run(["commit", "--no-edit"]); return .done }
        return try await outcome([op.rawValue, "--continue"])
    }

    public func abort(_ op: GitOperation) async throws { try await run([op.rawValue, "--abort"]) }

    // MARK: History

    public func log(_ ref: String = "HEAD", skip: Int = 0, limit: Int = 100) async throws -> [Commit] {
        let f = ["%H", "%h", "%an", "%ae", "%at", "%P", "%D", "%s", "%b"].joined(separator: "%x1f")
        let r = try await run(["log", "-z", "--format=" + f, "--skip=\(skip)", "-n", "\(limit)", ref, "--"])
        return r.out.split(separator: 0).compactMap { rec in
            let c = String(decoding: rec, as: UTF8.self).split(separator: "\u{1f}", maxSplits: 8, omittingEmptySubsequences: false).map(String.init)
            guard c.count == 9 else { return nil }
            return Commit(sha: c[0], short: c[1], author: c[2], email: c[3], date: Date(timeIntervalSince1970: Double(c[4]) ?? 0),
                          parents: c[5].split(separator: " ").map(String.init),
                          tags: c[6].components(separatedBy: ", ").filter { $0.hasPrefix("tag: ") }.map { String($0.dropFirst(5)) },
                          subject: c[7], body: c[8].trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }

    /// Commits on HEAD that no remote has yet.
    public func unpushed(upstream: String?) async -> Set<String> {
        let r = await Self.exec(["rev-list", "-n", "1000", "HEAD", "--not"] + (upstream.map { [$0] } ?? ["--remotes"]), cwd: root)
        return r.status == 0 ? Set(r.text.split(separator: "\n").map(String.init)) : []
    }

    public func checkoutCommit(_ sha: String) async throws { try await run(["switch", "--detach", sha]) }
    public func reset(to sha: String) async throws { try await run(["reset", "--mixed", "-q", sha]) }
    public func tag(_ name: String, at sha: String) async throws { try await run(["tag", "-a", "-m", name, "--", name, sha]) }
    public func deleteTag(_ name: String) async throws { try await run(["tag", "-d", "--", name]) }

    // MARK: Stashes

    public func stashes() async -> [Stash] {
        let r = await Self.exec(["stash", "list", "-z", "--format=%gd%x1f%H%x1f%ct%x1f%gs"], cwd: root)
        return r.out.split(separator: 0).compactMap {
            let c = String(decoding: $0, as: UTF8.self).split(separator: "\u{1f}", maxSplits: 3, omittingEmptySubsequences: false).map(String.init)
            return c.count == 4 ? Stash(ref: c[0], sha: c[1], date: Date(timeIntervalSince1970: Double(c[2]) ?? 0), message: c[3]) : nil
        }
    }

    public func stash(message: String) async throws { try await run(["stash", "push", "--include-untracked", "-m", message]) }

    /// Looks the stash up by hash, since stash@{n} shifts when others are added or removed.
    func stashRef(_ s: Stash) async throws -> String {
        guard let ref = await stashes().first(where: { $0.sha == s.sha })?.ref else { throw GitError("That stash no longer exists.") }
        return ref
    }
    public func popStash(_ s: Stash) async throws -> Outcome { try await outcome(["stash", "pop", stashRef(s)]) }
    public func dropStash(_ s: Stash) async throws { try await run(["stash", "drop", stashRef(s)]) }
    public func stashFiles(_ s: Stash) async -> [String] {
        await Self.exec(["stash", "show", "--include-untracked", "--name-only", "-z", s.sha], cwd: root).out.split(separator: 0).map { String(decoding: $0, as: UTF8.self) }
    }

    // MARK: Remotes

    public typealias Progress = @Sendable (String) -> Void

    public func remotes() async -> [String] {
        await Self.exec(["remote"], cwd: root).text.split(separator: "\n").map(String.init)
    }
    public func remoteURL(_ name: String) async -> String? { await line(["remote", "get-url", name]) }
    public func setRemote(_ name: String, url: String) async throws {
        let exists = await remotes().contains(name)
        if url.isEmpty { if exists { try await run(["remote", "remove", name]) } }
        else { try await run(["remote", exists ? "set-url" : "add", name, url]) }
    }

    public func fetch(_ p: Progress? = nil) async throws { try await run(Self.authArgs() + ["fetch", "--all", "--prune", "--progress"], onProgress: p) }

    public func pull(rebase: Bool = false, _ p: Progress? = nil) async throws -> Outcome {
        var flag: [String] = rebase ? ["--rebase"] : []
        if !rebase, await line(["config", "pull.rebase"]) == nil { flag = ["--no-rebase"] }
        let r = await Self.exec(Self.authArgs() + ["pull", "--no-edit", "--progress"] + flag, cwd: root, onProgress: p)
        if r.status == 0 { return .done }
        if try await status().files.contains(where: { $0.kind == .conflicted }) { return .conflicts }
        throw Self.failure(r)
    }

    /// Pulls only when no merge is needed; git refuses otherwise and leaves everything as it was.
    public func pullFastForward() async throws { try await run(Self.authArgs() + ["pull", "--ff-only", "--no-rebase"]) }

    /// Pushes to the branch's upstream, or publishes it to `remote` when there is none.
    public func push(_ branch: String, upstream: (remote: String, ref: String)?, remote: String, force: Bool = false, _ p: Progress? = nil) async throws {
        var a = Self.authArgs() + ["push", "--progress", "--follow-tags"]
        if force { a.append("--force-with-lease") }
        if let u = upstream { a += [u.remote, "refs/heads/\(branch):\(u.ref)"] }
        else { a += ["--set-upstream", remote, "refs/heads/\(branch):refs/heads/\(branch)"] }
        try await run(a, onProgress: p)
    }

    /// Browser URL for a remote, from any of git's URL spellings.
    public static func webURL(_ remote: String) -> URL? {
        var s = remote
        if s.hasSuffix(".git") { s.removeLast(4) }
        if !s.contains("://") {
            guard !s.hasPrefix("/"), !s.hasPrefix("."), let colon = s.firstIndex(of: ":") else { return nil }
            let host = s[..<colon].split(separator: "@").last ?? ""
            return URL(string: "https://\(host)/\(s[s.index(after: colon)...])")
        }
        guard let c = URLComponents(string: s), let host = c.host, ["http", "https", "ssh", "git"].contains(c.scheme) else { return nil }
        return URL(string: "https://\(host)\(c.path)")
    }

    // MARK: Config

    public func config(_ key: String) async -> String? { await line(["config", "--get", key]) }
    public func setConfig(_ key: String, _ value: String) async throws {
        if value.isEmpty { try await run(["config", "--local", "--unset", key], ok: [0, 5]) }
        else { try await run(["config", "--local", key, value]) }
    }

    // MARK: GitHub CLI

    static func gh(_ args: [String], cwd: String?) async throws -> Data {
        guard let exe = Shell.which("gh") else { throw GitError("This needs the GitHub CLI. Install it with: brew install gh, then run: gh auth login") }
        let r = await Shell.run(exe, args, cwd: cwd, env: ["GH_PROMPT_DISABLED": "1", "GIT_TERMINAL_PROMPT": "0"])
        guard r.status == 0 else { throw failure(r) }
        return r.out
    }
    public func pullRequests() async throws -> [PullRequest] {
        try JSONDecoder().decode([PullRequest].self, from: try await Self.gh(["pr", "list", "--limit", "50", "--json", "number,title,headRefName,isDraft,url,author,statusCheckRollup"], cwd: root))
    }
    public static func gitHubLogin() async throws -> String {
        String(decoding: try await gh(["api", "user", "--jq", ".login"], cwd: nil), as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    }
    public func checkoutPR(_ n: Int) async throws { _ = try await Self.gh(["pr", "checkout", "\(n)"], cwd: root) }
    public func publish(name: String, isPrivate: Bool) async throws {
        let hasCommits = await line(["rev-parse", "--verify", "-q", "HEAD"]) != nil
        guard hasCommits else { throw GitError("Make a first commit before publishing.") }
        _ = try await Self.gh(["repo", "create", name, isPrivate ? "--private" : "--public", "--source", root, "--remote", "origin", "--push"], cwd: root)
    }
    public static func hostedRepos() async throws -> [HostedRepo] {
        try JSONDecoder().decode([HostedRepo].self, from: try await gh(["repo", "list", "--limit", "300", "--json", "nameWithOwner,isPrivate,url"], cwd: nil))
    }
}
