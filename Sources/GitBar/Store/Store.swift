import GitCore
import ServiceManagement
import SwiftUI

@MainActor
final class Store: ObservableObject {
    @Published var pinned: Bool = Preferences.value(.pinned) ?? false {
        didSet { Preferences.set(pinned, for: .pinned) }
    }
    @Published var editorID: String = Preferences.value(.editor) ?? "" {
        didSet { Preferences.set(editorID, for: .editor) }
    }
    @Published var terminalID: String = Preferences.value(.terminal) ?? KnownApps.terminals[0].id {
        didSet { Preferences.set(terminalID, for: .terminal) }
    }
    @Published var menuBarStatus = MenuBarStatus.saved {
        didSet { Preferences.set(menuBarStatus.rawValue, for: .menuBarStatus) }
    }
    @Published var checksUpdates: Bool = Preferences.value(.checksUpdates) ?? true {
        didSet { Preferences.set(checksUpdates, for: .checksUpdates) }
    }
    @Published var notifiesChecks: Bool = Preferences.value(.notifiesChecks) ?? true {
        didSet {
            Preferences.set(notifiesChecks, for: .notifiesChecks)
            if !notifiesChecks { checkWatch = CheckWatch() }
        }
    }
    @Published var sideBySide: Bool = Preferences.value(.sideBySide) ?? false {
        didSet { Preferences.set(sideBySide, for: .sideBySide) }
    }
    @Published var hidesWhitespace: Bool = Preferences.value(.hidesWhitespace) ?? false {
        didSet {
            Preferences.set(hidesWhitespace, for: .hidesWhitespace)
            loadDiff()
        }
    }
    @Published var shortcut = Shortcut.saved
    @Published var opensAtLogin = SMAppService.mainApp.status == .enabled

    @Published var repos: [Repo] = []
    @Published var badges: [String: RepoBadge] = [:]
    @Published var overview = false
    @Published var repoActivity: [String: String] = [:]
    @Published var repoErrors: [String: String] = [:]

    @Published var tab = Tab.changes {
        didSet { if tab != oldValue { tabChanged() } }
    }
    @Published var foldout: Foldout?
    @Published var sheet: Sheet?
    @Published var error: String?
    @Published var notice: String?
    @Published var busy: String?
    @Published var progress = ""
    @Published var update: UpdateManifest?
    @Published var updateNote: String?

    @Published var repo: Repo?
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

    @Published var excluded: Set<String> = []
    @Published var partial: [String: PartialPick] = [:]
    @Published var selection: Set<String> = [] {
        didSet { if selection != oldValue { loadDiff() } }
    }
    @Published var diff: FileDiff?
    @Published var diffFile: FileChange?
    @Published var diffColors: [Int: [CodeSpan]] = [:]
    @Published var diffRows: [DiffRow] = []
    @Published var expanded: ExpandedDiff?
    @Published var conflictFile: ConflictFile?
    @Published var conflictChoices: [Int: ConflictChoice] = [:]
    @Published var summary = ""
    @Published var details = ""
    @Published var coAuthors: [CoAuthor] = []
    @Published var contributors: [CoAuthor] = []
    @Published var amending = false

    @Published var historyRef: String?
    @Published var historyScope = HistoryScope.behind
    @Published var comparison: BranchComparison?
    @Published var commits: [Commit] = []
    @Published var moreHistory = false
    @Published var unpushed: Set<String> = []
    @Published var commitIDs: Set<String> = [] {
        didSet { if commitIDs != oldValue { loadCommit() } }
    }
    @Published var commitFiles: [FileChange] = []
    @Published var commitFile: String? {
        didSet { if commitFile != oldValue { loadDiff() } }
    }
    @Published var rewritten: RewriteResult?

    let installedEditors = KnownApps.editors.filter { $0.appURL != nil }
    let installedTerminals = KnownApps.terminals.filter { $0.appURL != nil }
    let version = AppInfo.version
    var hidePanel: () -> Void = {}
    var choosingFile = false
    var panelVisible = false {
        didSet { if panelVisible != oldValue { visibilityChanged() } }
    }

    var watcher: Watcher?
    var drafts: [String: CommitMessage] = [:]
    var historyKey = ""
    var refreshing = false
    var refreshAgain = false
    var loadingBadges = false
    var loadingMore = false
    var lastAutoFetch: [String: Date] = [:]
    var diffTask: Task<Void, Never>?
    var noticeTask: Task<Void, Never>?
    var checkWatch = CheckWatch()
    var checksExpected: [String: Date] = [:]
    var lastCheckLook: [String: Date] = [:]
    var gitHubLogin: String?

    var git: Git { Git(repo?.path ?? "/") }

    init() {
        restoreDrafts()
        restoreRepositories()
        loadBadges()
        checkForUpdate()
        startTimers()
    }
}
