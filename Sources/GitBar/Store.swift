import AppKit
import SwiftUI
import ServiceManagement
import GitCore

struct Repo: Identifiable, Hashable {
    let path: String
    var id: String { path }
    var name: String { (path as NSString).lastPathComponent }
    var folder: String { ((path as NSString).deletingLastPathComponent as NSString).abbreviatingWithTildeInPath }
    var exists: Bool { FileManager.default.fileExists(atPath: path) }
}

struct RepoBadge: Equatable {
    var changes = 0, ahead = 0, behind = 0, conflicts = 0
    var branch: String?
    /// Work that exists only on this Mac.
    var isWaiting: Bool { changes > 0 || ahead > 0 }
    init() {}
    init(_ s: Status) {
        changes = s.files.count; ahead = s.ahead; behind = s.behind; branch = s.branch
        conflicts = s.files.filter { $0.kind == .conflicted }.count
    }
}
struct PartialPick { var diff: FileDiff; var excluded: Set<Int> }

enum MergeMode: String { case merge = "Merge", squash = "Squash and merge", rebase = "Rebase" }

struct Confirm {
    var title: String, message: String, button: String
    var destructive = true
    var action: @MainActor () -> Void
}

enum Sheet {
    case newBranch(from: String?, label: String)
    case rename(Branch), deleteBranch(Branch), switching(Branch)
    case merge(MergeMode)
    case clone, create(String), publishRepo, repoSettings, appSettings, tag(Commit), tidy([Commit], squash: String?)
    case confirm(Confirm)
}

enum Tab { case changes, history }
enum Foldout { case repos, branches }

struct Editor: Identifiable, Hashable {
    let id: String, name: String
    static let editors = [Editor(id: "com.microsoft.VSCode", name: "VS Code"), Editor(id: "com.todesktop.230313mzl4w4u92", name: "Cursor"),
                          Editor(id: "com.exafunction.windsurf", name: "Windsurf"), Editor(id: "dev.zed.Zed", name: "Zed"),
                          Editor(id: "com.sublimetext.4", name: "Sublime Text"), Editor(id: "com.jetbrains.intellij", name: "IntelliJ IDEA"),
                          Editor(id: "com.jetbrains.WebStorm", name: "WebStorm"), Editor(id: "com.apple.dt.Xcode", name: "Xcode"),
                          Editor(id: "com.apple.TextEdit", name: "TextEdit")]
    static let terminals = [Editor(id: "com.apple.Terminal", name: "Terminal"), Editor(id: "com.googlecode.iterm2", name: "iTerm"),
                            Editor(id: "com.mitchellh.ghostty", name: "Ghostty"), Editor(id: "dev.warp.Warp-Stable", name: "Warp")]
    var appURL: URL? { NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) }
}

@MainActor
final class Store: ObservableObject {
    // App
    @Published var repos: [Repo] = []
    @Published var badges: [String: RepoBadge] = [:]
    @Published var pinned = UserDefaults.standard.bool(forKey: "pinned") { didSet { UserDefaults.standard.set(pinned, forKey: "pinned") } }
    @Published var editorID = UserDefaults.standard.string(forKey: "editor") ?? "" { didSet { UserDefaults.standard.set(editorID, forKey: "editor") } }
    @Published var terminalID = UserDefaults.standard.string(forKey: "terminal") ?? "com.apple.Terminal" { didSet { UserDefaults.standard.set(terminalID, forKey: "terminal") } }
    @Published var menuBarStatus = MenuBarStatus(rawValue: UserDefaults.standard.string(forKey: "menuBarStatus") ?? "") ?? .dot {
        didSet { UserDefaults.standard.set(menuBarStatus.rawValue, forKey: "menuBarStatus") }
    }
    @Published var checksUpdates = UserDefaults.standard.object(forKey: "checksUpdates") as? Bool ?? true {
        didSet { UserDefaults.standard.set(checksUpdates, forKey: "checksUpdates") }
    }
    @Published var notifiesChecks = UserDefaults.standard.object(forKey: "notifiesChecks") as? Bool ?? true {
        didSet { UserDefaults.standard.set(notifiesChecks, forKey: "notifiesChecks"); if !notifiesChecks { checkWatch = CheckWatch() } }
    }
    var checkWatch = CheckWatch()
    var checksExpected: [String: Date] = [:]
    var lastCheckLook: [String: Date] = [:]
    var gitHubLogin: String?
    /// A release newer than this app.
    @Published var update: String?
    @Published var updateNote: String?
    @Published private(set) var shortcut = Shortcut.saved
    @Published var opensAtLogin = SMAppService.mainApp.status == .enabled
    @Published var tab = Tab.changes { didSet { if tab != oldValue { tabChanged() } } }
    @Published var foldout: Foldout?
    @Published var overview = false
    @Published var repoActivity: [String: String] = [:]
    @Published var repoErrors: [String: String] = [:]
    @Published var sheet: Sheet?
    @Published var error: String?
    @Published var notice: String?
    @Published var busy: String?
    @Published var progress = ""
    let installedEditors = Editor.editors.filter { $0.appURL != nil }
    let installedTerminals = Editor.terminals.filter { $0.appURL != nil }
    var hidePanel: () -> Void = {}
    /// nil when run outside the app bundle, as in development.
    let version = Bundle.main.bundleIdentifier == nil ? nil : Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
    var choosingFile = false
    var panelVisible = false { didSet { if panelVisible != oldValue { visibilityChanged() } } }

    // Current repository
    @Published private(set) var repo: Repo?
    @Published var status = Status()
    @Published var loaded = false
    @Published var loadError: String?
    @Published var operation: GitOperation?
    @Published var operationBranch: String?
    @Published var branches: [Branch] = []
    @Published var defaultBranch: String?
    @Published var recent: [String] = []
    @Published var stashes: [Stash] = []
    @Published var remote: String?
    @Published var webURL: URL?
    @Published var lastFetch: Date?
    @Published var fetching = false
    @Published var pullRequests: [PullRequest]?
    @Published var pullRequestError: String?
    @Published var showsPullRequests = false

    // Changes
    @Published var excluded: Set<String> = []
    @Published var partial: [String: PartialPick] = [:]
    @Published var selection: Set<String> = [] { didSet { if selection != oldValue { loadDiff() } } }
    @Published var diff: FileDiff?
    @Published var diffFile: FileChange?
    @Published var diffColors: [Int: [CodeSpan]] = [:]
    /// Kept rather than computed in the view, which redraws on every keystroke.
    @Published var diffRows: [DiffRow] = []
    @Published var sideBySide = UserDefaults.standard.bool(forKey: "sideBySide") { didSet { UserDefaults.standard.set(sideBySide, forKey: "sideBySide") } }
    @Published var summary = ""
    @Published var details = ""
    @Published var amending = false
    private var drafts: [String: (String, String)] = [:]

    // History
    @Published var historyRef: String?          // nil = current branch
    @Published var commits: [Commit] = []
    @Published var moreHistory = false
    @Published var unpushed: Set<String> = []
    @Published var commitID: String? { didSet { if commitID != oldValue { loadCommit() } } }
    @Published var commitFiles: [FileChange] = []
    @Published var commitFile: String? { didSet { if commitFile != oldValue { loadDiff() } } }

    private var watcher: Watcher?
    private var refreshing = false, refreshAgain = false
    /// The last tidy-up, while it can still be undone.
    @Published var rewritten: RewriteResult?
    private var diffTask: Task<Void, Never>?
    private var historyKey = ""
    private var noticeTask: Task<Void, Never>?

    var git: Git { Git(repo?.path ?? "/") }
    /// Repositories with uncommitted changes or commits to push.
    var waiting: [Repo] { repos.filter { badges[$0.path]?.isWaiting == true } }
    var current: Branch? { branches.first(where: \.isHead) }
    var branchLabel: String { status.branch ?? operationBranch ?? status.oid.map { "Detached at \($0.prefix(7))" } ?? "No branch" }
    var commit: Commit? { commits.first { $0.sha == commitID } }
    var conflicts: [FileChange] { status.files.filter { $0.kind == .conflicted } }
    var isGitHub: Bool { webURL?.host?.contains("github") == true }
    var editor: Editor? { installedEditors.first { $0.id == editorID } ?? installedEditors.first }

    init() {
        repos = (UserDefaults.standard.stringArray(forKey: "repos") ?? []).map(Repo.init)
        let last = UserDefaults.standard.string(forKey: "selected")
        if let r = repos.first(where: { $0.path == last }) ?? repos.first { select(r) }
        loadBadges()
        checkForUpdate()
        // Keeps the menu bar icon current while the window is closed.
        let t = Timer(timeInterval: 120, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                if self?.menuBarStatus != .off { self?.loadBadges() }
                self?.checkForUpdate()
            }
        }
        t.tolerance = 30
        RunLoop.main.add(t, forMode: .common)
        let c = Timer(timeInterval: 60, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.pollChecks() } }
        c.tolerance = 15
        RunLoop.main.add(c, forMode: .common)
    }

    // MARK: Repositories

    func select(_ r: Repo) {
        foldout = nil; overview = false
        guard r != repo else { return }
        if let repo { drafts[repo.path] = (summary, details) }
        repo = r
        UserDefaults.standard.set(r.path, forKey: "selected")
        (summary, details) = drafts[r.path] ?? ("", "")
        status = Status(); loaded = false; loadError = nil; operation = nil; operationBranch = nil
        branches = []; recent = []; stashes = []; remote = nil; webURL = nil; lastFetch = nil; defaultBranch = nil
        pullRequests = nil; pullRequestError = nil
        excluded = []; partial = [:]; selection = []; amending = false
        rewritten = nil
        historyRef = nil; commits = []; historyKey = ""; unpushed = []; commitID = nil; commitFiles = []; commitFile = nil
        diff = nil; diffFile = nil
        if panelVisible { watch() }
        refresh()
    }

    private func saveRepos() {
        repos.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        UserDefaults.standard.set(repos.map(\.path), forKey: "repos")
    }

    func chooseFolder() {
        guard let urls = pick("Add", message: "Choose a repository, or a folder that contains repositories.", multiple: true) else { return }
        add(urls)
    }

    func pick(_ button: String, message: String, multiple: Bool = false) -> [URL]? {
        let p = NSOpenPanel()
        p.canChooseFiles = false; p.canChooseDirectories = true; p.canCreateDirectories = true
        p.allowsMultipleSelection = multiple
        p.prompt = button; p.message = message
        p.level = .modalPanel
        choosingFile = true
        defer { choosingFile = false }
        NSApp.activate(ignoringOtherApps: true)
        return p.runModal() == .OK ? p.urls : nil
    }

    func add(_ urls: [URL]) {
        Task {
            var found: [String] = []
            for u in urls {
                if let top = await Git.topLevel(of: u.path) { found.append(top) }
                else {
                    let path = u.path
                    let inside = await Task.detached { Git.discover(in: path) }.value
                    if inside.isEmpty && urls.count == 1 { sheet = .create(path); return }
                    found += inside
                }
            }
            guard !found.isEmpty else { error = "No git repositories found there."; return }
            register(found)
        }
    }

    func register(_ paths: [String]) {
        let new = Set(paths).subtracting(repos.map(\.path))
        repos += new.map(Repo.init)
        saveRepos()
        if new.count > 1 { say("Added \(new.count) repositories") }
        if let first = paths.first, let r = repos.first(where: { $0.path == first }) { select(r) }
        loadBadges()
    }

    func remove(_ r: Repo) {
        repos.removeAll { $0 == r }
        saveRepos()
        if repo == r {
            repo = nil; watcher = nil
            let wasOverview = overview
            if let n = repos.first { select(n); overview = wasOverview } else { status = Status(); branches = []; loaded = false; foldout = nil; overview = false }
        }
    }

    private var loadingBadges = false
    func loadBadges() {
        guard !loadingBadges else { return }
        loadingBadges = true
        let paths = repos.filter(\.exists).map(\.path)
        Task {
            defer { loadingBadges = false }
            await withTaskGroup(of: (String, RepoBadge?).self) { group in
                var it = paths.makeIterator()
                func next() {
                    guard let p = it.next() else { return }
                    group.addTask {
                        guard let s = try? await Git(p).status() else { return (p, nil) }
                        return (p, RepoBadge(s))
                    }
                }
                for _ in 0..<5 { next() }
                for await (p, b) in group { if badges[p] != b { badges[p] = b }; next() }
            }
        }
    }

    // MARK: Loading

    private func visibilityChanged() {
        if panelVisible { watch(); refresh() } else { watcher = nil; foldout = nil }
    }

    private func watch() {
        guard let repo, repo.exists else { watcher = nil; return }
        watcher = Watcher(repo.path) { [weak self] in MainActor.assumeIsolated { self?.refresh() } }
    }

    func refresh() {
        guard repo != nil else { return }
        if refreshing { refreshAgain = true; return }
        refreshing = true
        Task {
            repeat { refreshAgain = false; await load() } while refreshAgain
            refreshing = false
        }
    }

    private func load() async {
        guard let r = repo else { return }
        let g = Git(r.path)
        do {
            guard r.exists else { throw GitError("This folder has been moved or deleted.") }
            async let s = g.status(), b = g.branches(), st = g.stashes(), op = g.operation(), rm = g.remotes(), rec = g.recentBranches()
            let (status, branches, stashes, op_, remotes, recent) = try await (s, b, st, op, rm, rec)
            let def = await g.defaultBranch(branches)
            let head = branches.first(where: \.isHead)
            let name = head?.upstreamRemote ?? (remotes.contains("origin") ? "origin" : remotes.first)
            let url: String? = if let name { await g.remoteURL(name) } else { nil }
            let unpushed = await g.unpushed(upstream: status.upstream)
            let fetched = (try? FileManager.default.attributesOfItem(atPath: await g.gitDir() + "/FETCH_HEAD"))?[.modificationDate] as? Date
            guard repo == r else { return }
            if self.status != status { self.status = status }
            if self.branches != branches { self.branches = branches }
            self.stashes = stashes; operation = op_?.0; operationBranch = op_?.1
            self.recent = recent; defaultBranch = def; remote = name; webURL = url.flatMap(Git.webURL)
            self.unpushed = unpushed; lastFetch = fetched
            badges[r.path] = RepoBadge(status)
            loadError = nil; loaded = true

            let paths = Set(status.files.map(\.path))
            excluded.formIntersection(paths)
            partial = partial.filter { paths.contains($0.key) }
            let kept = selection.intersection(paths)
            if kept.isEmpty, let f = status.files.first { selection = [f.path] } else if kept != selection { selection = kept }
            if panelVisible { lookForChecks() }
            await loadHistory()
            if tab == .changes { loadDiff() }
            if panelVisible, name != nil, busy == nil, Date().timeIntervalSince(fetched ?? .distantPast) > 600 { backgroundFetch() }
        } catch {
            guard repo == r else { return }
            loadError = error.localizedDescription; loaded = true
        }
    }

    private var lastAutoFetch: [String: Date] = [:]
    private func backgroundFetch() {
        guard let r = repo, !fetching, Date().timeIntervalSince(lastAutoFetch[r.path] ?? .distantPast) > 600 else { return }
        lastAutoFetch[r.path] = Date()
        fetching = true
        Task { try? await Git(r.path).fetch(); fetching = false; refresh() }
    }

    private func tabChanged() {
        diff = nil; diffFile = nil
        if tab == .history, commitID == nil { commitID = commits.first?.sha }
        loadDiff()
    }

    func loadHistory(force: Bool = false) async {
        guard let r = repo else { return }
        if let h = historyRef, !branches.contains(where: { $0.ref == h }) { historyRef = nil }
        let ref = historyRef ?? "HEAD"
        let key = ref + (status.oid ?? "") + branches.map { $0.ref + "\($0.date.timeIntervalSince1970)" }.joined()
        guard force || key != historyKey else { return }
        let list = status.oid == nil && historyRef == nil ? [] : (try? await Git(r.path).log(ref, limit: max(100, min(commits.count, 1000)))) ?? []
        guard repo == r, ref == historyRef ?? "HEAD" else { return }
        historyKey = key
        commits = list; moreHistory = list.count >= 100
        if commit == nil { commitID = tab == .history ? list.first?.sha : nil }
    }

    func showHistory(of ref: String?) { historyRef = ref; commits = []; commitID = nil; Task { await loadHistory(force: true) } }

    private var loadingMore = false
    func loadMoreHistory() {
        guard moreHistory, !loadingMore, let r = repo else { return }
        loadingMore = true
        let ref = historyRef ?? "HEAD", key = historyKey
        Task {
            let more = (try? await Git(r.path).log(ref, skip: commits.count)) ?? []
            loadingMore = false
            guard repo == r, key == historyKey else { return }
            let have = Set(commits.map(\.sha))
            commits += more.filter { !have.contains($0.sha) }; moreHistory = more.count == 100
        }
    }

    private func loadCommit() {
        commitFiles = []; commitFile = nil
        guard let c = commit else { return }
        let g = git
        Task {
            let f = (try? await g.files(in: c)) ?? []
            guard commitID == c.sha else { return }
            commitFiles = f; commitFile = f.first?.path
        }
    }

    func loadDiff() {
        diffTask?.cancel()
        let g = git
        let file: FileChange?, c: Commit?
        if tab == .history { c = commit; file = commitFiles.first { $0.path == commitFile } }
        else { c = nil; file = selection.count == 1 ? status.files.first { $0.path == selection.first } : nil }
        guard let file else { diff = nil; diffFile = nil; return }
        diffTask = Task {
            do {
                let d = if let c { try await g.diff(file, in: c) } else { try await g.diff(file) }
                guard !Task.isCancelled else { return }
                if c == nil { carryPartial(file.path, to: d) }
                guard diff != d || diffFile != file else { return }
                let (colors, rows) = await Task.detached { (d.highlighted(path: file.path), d.sideBySide) }.value
                guard !Task.isCancelled else { return }
                diffColors = colors; diffRows = rows; diff = d; diffFile = file
            } catch {
                guard !Task.isCancelled else { return }
                diff = FileDiff(); diffFile = file
            }
        }
    }

    /// Keeps left-out lines left out when the file is edited after picking them.
    private func carryPartial(_ path: String, to d: FileDiff) {
        guard let p = partial[path], p.diff != d else { return }
        var left = p.diff.lines.filter { p.excluded.contains($0.id) }.map(\.raw)
        var ids: Set<Int> = []
        for l in d.lines where l.isChange {
            if let i = left.firstIndex(of: l.raw) { left.remove(at: i); ids.insert(l.id) }
        }
        setPartial(path, d, ids)
    }

    // MARK: Choosing what to commit

    enum Check { case on, off, mixed }
    func check(_ f: FileChange) -> Check { excluded.contains(f.path) ? .off : (partial[f.path] == nil ? .on : .mixed) }
    var allCheck: Check {
        let on = status.files.filter { !excluded.contains($0.path) }.count
        return on == 0 ? .off : (on == status.files.count && partial.isEmpty ? .on : .mixed)
    }
    func toggle(_ f: FileChange) {
        let paths = selection.contains(f.path) ? selection : [f.path]
        let include = check(f) != .on
        for p in paths { partial[p] = nil }
        if include { excluded.subtract(paths) } else { excluded.formUnion(paths) }
    }
    func toggleAll() {
        let include = allCheck != .on
        partial = [:]
        excluded = include ? [] : Set(status.files.map(\.path))
    }

    var canPickLines: Bool {
        guard tab == .changes, operation == nil, let d = diff, let f = diffFile else { return false }
        return d.canSelectLines && !d.isBinary && (f.kind == .modified || f.kind == .added) && !f.submodule
    }
    func isPicked(_ line: DiffLine) -> Bool {
        guard let f = diffFile, !excluded.contains(f.path) else { return false }
        return partial[f.path]?.excluded.contains(line.id) != true
    }
    func toggle(lines ids: [Int]) {
        guard let d = diff, let f = diffFile, !ids.isEmpty else { return }
        let all = Set(d.lines.filter(\.isChange).map(\.id))
        var out = excluded.contains(f.path) ? all : partial[f.path]?.excluded ?? []
        if out.isDisjoint(with: ids) { out.formUnion(ids) } else { out.subtract(ids) }
        setPartial(f.path, d, out)
    }
    private func setPartial(_ path: String, _ d: FileDiff, _ out: Set<Int>) {
        partial[path] = nil; excluded.remove(path)
        if out.isEmpty { return }
        if out.count == d.lines.filter(\.isChange).count { excluded.insert(path) }
        else { partial[path] = PartialPick(diff: d, excluded: out) }
    }

    // MARK: Running actions

    func say(_ s: String) {
        notice = s
        noticeTask?.cancel()
        noticeTask = Task { try? await Task.sleep(for: .seconds(3)); if !Task.isCancelled { notice = nil } }
    }

    /// Runs one repository action at a time, with its label shown in the toolbar and failures in a banner.
    func perform(_ label: String, _ work: @escaping @MainActor (Git) async throws -> Void) {
        guard !overviewBusy else { say("Wait for the other repositories to finish"); return }
        guard busy == nil else { say("Wait for “\(busy!)” to finish"); return }
        busy = label; progress = ""; error = nil; sheet = nil; foldout = nil
        let g = git
        Task {
            do { try await work(g) } catch { self.error = error.localizedDescription }
            busy = nil; progress = ""
            refresh()
        }
    }

    private func report(_ o: Outcome, _ done: String, nothing: String = "Already up to date") {
        switch o {
        case .done: say(done)
        case .nothing: say(nothing)
        case .conflicts: tab = .changes; say("Resolve the conflicts to continue")
        }
    }

    private var onProgress: Git.Progress { { [weak self] s in Task { @MainActor in self?.progress = s } } }

    /// The top layer closes first; false when there was nothing to close.
    func dismissTop() -> Bool {
        if sheet != nil { sheet = nil } else if foldout != nil { foldout = nil } else if overview, repo != nil { overview = false } else if error != nil { error = nil } else { return false }
        return true
    }

    // MARK: Commit actions

    var commitCount: Int { status.files.filter { !excluded.contains($0.path) }.count }
    var canCommit: Bool { busy == nil && operation == nil && conflicts.isEmpty && !summary.trimmingCharacters(in: .whitespaces).isEmpty && (commitCount > 0 || amending) }

    func commitChanges() {
        guard canCommit else { return }
        let files = status.files.filter { !excluded.contains($0.path) }
        let picks = partial.mapValues { ($0.diff, $0.excluded) }
        let message = details.isEmpty ? summary : summary + "\n\n" + details
        let amend = amending, r = repo
        perform(amend ? "Amending" : "Committing") { g in
            try await g.commit(message: message, files: files, partial: picks, amend: amend)
            guard self.repo == r else { if let r { self.drafts[r.path] = nil }; return }
            self.summary = ""; self.details = ""; self.amending = false; self.partial = [:]
        }
    }

    func startAmend() {
        Task {
            guard let c = try? await git.log(limit: 1).first else { return }
            amending = true; summary = c.subject; details = c.body; tab = .changes
        }
    }
    func stopAmend() { amending = false; summary = ""; details = "" }

    func undoCommit() {
        perform("Undoing commit") { g in
            let parts = try await g.undoCommit().split(separator: "\n", maxSplits: 1).map(String.init)
            self.summary = parts.first ?? ""
            self.details = parts.count > 1 ? parts[1].trimmingCharacters(in: .whitespacesAndNewlines) : ""
            self.tab = .changes
        }
    }

    func askDiscard(_ files: [FileChange]) {
        guard !files.isEmpty else { return }
        guard operation == nil else { error = "Finish or abort the \(operation!.title.lowercased()) before discarding changes."; return }
        guard !files.contains(where: { $0.kind == .conflicted }) else { error = "Resolve the conflicted files first, then discard."; return }
        sheet = .confirm(Confirm(title: files.count == 1 ? "Discard changes to \(files[0].name)?" : "Discard changes to \(files.count) files?",
                                 message: "Files go back to the last commit. The current versions are moved to the Trash.", button: "Discard") {
            self.perform("Discarding") { try await $0.discard(files) }
        })
    }

    func ignore(_ pattern: String) { do { try git.ignore(pattern) } catch { self.error = error.localizedDescription }; refresh() }

    // MARK: Branch actions

    func switchTo(_ b: Branch) {
        foldout = nil
        guard !b.isHead else { return }
        if status.files.isEmpty { checkout(b) } else { sheet = .switching(b) }
    }
    func checkout(_ b: Branch, stashFirst: Bool = false) {
        let locals = branches, from = branchLabel
        perform("Switching to \(b.shortName)") { g in
            if stashFirst { try await g.stash(message: "Changes on \(from)") }
            try await g.switchTo(b, locals: locals)
        }
    }
    func createBranch(_ name: String, from: String?) {
        perform("Creating \(name)") { try await $0.createBranch(name, from: from) }
    }
    func integrate(_ b: Branch, _ mode: MergeMode) {
        let into = branchLabel
        perform(mode == .rebase ? "Rebasing" : "Merging") { g in
            switch mode {
            case .merge: self.report(try await g.merge(b.name), "Merged \(b.name) into \(into)")
            case .squash:
                let o = try await g.squashMerge(b.name)
                if o == .conflicts { self.summary = "Squash merge \(b.name)" }
                self.report(o, "Squashed \(b.name) into \(into)")
            case .rebase: self.report(try await g.rebase(onto: b.name), "Rebased \(into) onto \(b.name)")
            }
        }
    }
    func continueOperation() {
        guard let op = operation else { return }
        perform("Continuing") { self.report(try await $0.continueOperation(op), "\(op.title) finished") }
    }
    func askAbort() {
        guard let op = operation else { return }
        sheet = .confirm(Confirm(title: "Abort \(op.title.lowercased())?", message: "Any conflicts you have resolved so far are lost.", button: "Abort") {
            self.perform("Aborting") { try await $0.abort(op) }
        })
    }
    func loadPullRequests() {
        let g = git, r = repo
        pullRequestError = nil
        Task {
            do { let p = try await g.pullRequests(); if repo == r { await received(p, for: g.root) } }
            catch { if repo == r { pullRequestError = error.localizedDescription } }
        }
    }

    // MARK: Commit menu actions

    func cherryPick(_ c: Commit) { perform("Cherry-picking") { self.report(try await $0.cherryPick(c), "Cherry-picked \(c.short)", nothing: "Nothing to apply") } }
    func revert(_ c: Commit) { perform("Reverting") { self.report(try await $0.revert(c), "Reverted \(c.short)") } }
    func askReset(_ c: Commit) {
        sheet = .confirm(Confirm(title: "Reset to \(c.short)?", message: "Later commits are removed from \(branchLabel). Their changes stay in your working copy.", button: "Reset") {
            self.perform("Resetting") { try await $0.reset(to: c.sha) }
        })
    }

    // MARK: Stash

    func stashAll() { let n = branchLabel; perform("Stashing") { try await $0.stash(message: "Changes on \(n)"); self.say("Changes stashed") } }
    func restore(_ s: Stash) { perform("Restoring stash") { self.report(try await $0.popStash(s), "Stash restored") } }
    func askDrop(_ s: Stash) {
        sheet = .confirm(Confirm(title: "Discard this stash?", message: "“\(s.message)” is deleted for good.", button: "Discard") {
            self.perform("Discarding stash") { try await $0.dropStash(s) }
        })
    }

    // MARK: Sync

    enum Sync { case publishRepo, publishBranch, pull, push, fetch }
    var sync: Sync {
        if remote == nil { return .publishRepo }
        if status.branch == nil || status.oid == nil { return .fetch }
        if status.upstream == nil { return .publishBranch }
        return status.behind > 0 ? .pull : (status.ahead > 0 ? .push : .fetch)
    }
    func runSync() {
        switch sync {
        case .publishRepo: sheet = .publishRepo
        case .publishBranch, .push: push()
        case .pull: pull()
        case .fetch: fetch()
        }
    }
    func fetch() { let p = onProgress; perform("Fetching") { try await $0.fetch(p) } }
    func pull(rebase: Bool = false) { let p = onProgress; perform("Pulling") { self.report(try await $0.pull(rebase: rebase, p), "Pulled latest changes") } }

    func push(force: Bool = false, then: (@MainActor () -> Void)? = nil) {
        guard let name = status.branch, let remote else { error = "Switch to a branch before pushing."; return }
        var up: (remote: String, ref: String)?
        if status.upstream != nil, let b = current, let r = b.upstreamRemote, let ref = b.upstreamRef { up = (r, ref) }
        let go: @MainActor () -> Void = {
            let p = self.onProgress
            self.perform(force ? "Force pushing" : "Pushing") {
                try await $0.push(name, upstream: up, remote: remote, force: force, p)
                if self.isGitHub { self.checksExpected[$0.root] = Date().addingTimeInterval(300) }
                self.say("Pushed \(name)"); then?()
            }
        }
        if force {
            sheet = .confirm(Confirm(title: "Force push \(name)?", message: "This replaces the branch on \(remote) with yours. It stops if someone else pushed since your last fetch.", button: "Force push", action: go))
        } else if let up, up.ref != "refs/heads/" + name {
            sheet = .confirm(Confirm(title: "Push \(name) to \(status.upstream ?? "")?", message: "This branch tracks a branch with a different name.", button: "Push", destructive: false, action: go))
        } else { go() }
    }

    func createPullRequest() {
        guard let webURL, let name = status.branch else { return }
        let enc = name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name
        let open: @MainActor () -> Void = { if let u = URL(string: "\(webURL.absoluteString)/compare/\(enc)?expand=1") { self.open(u) } }
        if status.upstream == nil || status.ahead > 0 {
            sheet = .confirm(Confirm(title: "Push \(name) first?", message: "Your latest commits aren't on \(remote ?? "the remote") yet. They need to be there before you open a pull request.", button: "Push and continue", destructive: false) {
                self.push(then: open)
            })
        } else { open() }
    }

    // MARK: Opening things elsewhere

    func open(_ u: URL) { NSWorkspace.shared.open(u) }
    func openWeb(_ path: String = "") { if let w = webURL, let u = URL(string: w.absoluteString + path) { open(u) } }
    func openInEditor(_ path: String? = nil) {
        guard let repo, let app = editor?.appURL else { return }
        launch(URL(fileURLWithPath: path.map { repo.path + "/" + $0 } ?? repo.path), app)
    }
    func openTerminal() {
        guard let repo, let app = (installedTerminals.first { $0.id == terminalID } ?? installedTerminals.first)?.appURL else { return }
        launch(URL(fileURLWithPath: repo.path), app)
    }
    private func launch(_ u: URL, _ app: URL) {
        NSWorkspace.shared.open([u], withApplicationAt: app, configuration: .init()) { _, e in
            if let e { Task { @MainActor in self.error = e.localizedDescription } }
        }
    }
    func reveal(_ path: String? = nil, in r: Repo? = nil) {
        guard let r = r ?? repo else { return }
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path.map { r.path + "/" + $0 } ?? r.path)])
    }
    func copy(_ s: String) {
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(s, forType: .string)
        say("Copied")
    }
    /// Once a day on its own, or right away when asked.
    func checkForUpdate(now: Bool = false) {
        guard let version else { if now { updateNote = "Development builds don't check" }; return }
        let last = UserDefaults.standard.object(forKey: "lastUpdateCheck") as? Date ?? .distantPast
        guard now || (checksUpdates && Date().timeIntervalSince(last) > 86_400) else { return }
        UserDefaults.standard.set(Date(), forKey: "lastUpdateCheck")
        if now { updateNote = "Checking…" }
        Task {
            do {
                let new = try await Updates.latest()
                update = Updates.isNewer(new, than: version) ? new : nil
                updateNote = update == nil ? "You have the latest version" : nil
            } catch { if now { updateNote = "Couldn't check: \(error.localizedDescription)" } }
        }
    }

    func setShortcut(_ s: Shortcut?) {
        guard HotKey.shared.register(s) else {
            HotKey.shared.register(shortcut)
            say("\(s?.label ?? "") is already used by another app")
            return
        }
        shortcut = s; Shortcut.saved = s
    }
    func toggleLogin() {
        do { if opensAtLogin { try SMAppService.mainApp.unregister() } else { try SMAppService.mainApp.register() } }
        catch { self.error = "Couldn't change Open at Login: \(error.localizedDescription)" }
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }
}
