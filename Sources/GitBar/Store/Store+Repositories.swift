import Foundation
import GitCore

extension Store {
    func restoreRepositories() {
        let paths: [String] = Preferences.value(.repos) ?? []
        let last: String? = Preferences.value(.selected)
        repos = paths.map(Repo.init)
        if let repo = repos.first(where: { $0.path == last }) ?? repos.first { select(repo) }
    }

    func select(_ r: Repo) {
        foldout = nil
        overview = false
        guard r != repo else { return }
        if let repo { drafts[repo.path] = message }
        repo = r
        Preferences.set(r.path, for: .selected)
        message = drafts[r.path] ?? CommitMessage()
        contributors = []
        status = Status()
        loaded = false
        loadError = nil
        operation = nil
        operationBranch = nil
        branches = []
        recent = []
        stashes = []
        remote = nil
        webURL = nil
        lastFetch = nil
        defaultBranch = nil
        pullRequests = nil
        pullRequestError = nil
        excluded = []
        partial = [:]
        selection = []
        amending = false
        rewritten = nil
        historyRef = nil
        comparison = nil
        commits = []
        historyKey = ""
        unpushed = []
        commitIDs = []
        commitFiles = []
        commitFile = nil
        diff = nil
        diffFile = nil
        if panelVisible { watch() }
        refresh()
    }

    func saveRepos() {
        repos.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        Preferences.set(repos.map(\.path), for: .repos)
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
            repo = nil
            watcher = nil
            let wasOverview = overview
            if let n = repos.first {
                select(n)
                overview = wasOverview
            } else {
                status = Status()
                branches = []
                loaded = false
                foldout = nil
                overview = false
            }
        }
    }
}
