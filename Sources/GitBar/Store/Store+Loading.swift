import Foundation
import GitCore

extension Store {
    func visibilityChanged() {
        if panelVisible {
            watch()
            refresh()
        } else {
            watcher = nil
            foldout = nil
        }
    }

    func watch() {
        guard let repo, repo.exists else {
            watcher = nil
            return
        }
        watcher = Watcher(repo.path) { [weak self] in MainActor.assumeIsolated { self?.refresh() } }
    }

    func refresh() {
        guard repo != nil else { return }
        if refreshing {
            refreshAgain = true
            return
        }
        refreshing = true
        Task {
            repeat {
                refreshAgain = false
                await load()
            } while refreshAgain
            refreshing = false
        }
    }

    func load() async {
        guard let repo else { return }
        do {
            let snapshot = try await RepoSnapshot.read(repo)
            guard self.repo == repo else { return }
            apply(snapshot, to: repo)
            keepSelection()
            if panelVisible { lookForChecks() }
            await loadHistory()
            if tab == .changes { loadDiff() }
            if panelVisible, busy == nil, isFetchDue { backgroundFetch() }
        } catch {
            guard self.repo == repo else { return }
            loadError = error.localizedDescription
            loaded = true
        }
    }

    private var isFetchDue: Bool {
        remote != nil
            && Date().timeIntervalSince(lastFetch ?? .distantPast) > Timing.backgroundFetch
    }

    private func apply(_ snapshot: RepoSnapshot, to repo: Repo) {
        if status != snapshot.status { status = snapshot.status }
        if branches != snapshot.branches { branches = snapshot.branches }
        operation = snapshot.operation
        operationBranch = snapshot.operationBranch
        defaultBranch = snapshot.defaultBranch
        recent = snapshot.recent
        stashes = snapshot.stashes
        remote = snapshot.remote
        webURL = snapshot.webURL
        unpushed = snapshot.unpushed
        lastFetch = snapshot.lastFetch
        badges[repo.path] = RepoBadge(snapshot.status)
        loadError = nil
        loaded = true
    }

    private func keepSelection() {
        let paths = Set(status.files.map(\.path))
        excluded.formIntersection(paths)
        partial = partial.filter { paths.contains($0.key) }
        let kept = selection.intersection(paths)
        if kept.isEmpty, let first = status.files.first {
            selection = [first.path]
        } else if kept != selection {
            selection = kept
        }
    }

    func backgroundFetch() {
        guard let r = repo, !fetching,
            Date().timeIntervalSince(lastAutoFetch[r.path] ?? .distantPast) > Timing.backgroundFetch
        else { return }
        lastAutoFetch[r.path] = Date()
        fetching = true
        Task {
            try? await Git(r.path).fetch()
            fetching = false
            refresh()
        }
    }
}
