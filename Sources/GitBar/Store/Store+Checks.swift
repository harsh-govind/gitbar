import AppKit
import GitCore

extension Store {
    func pollChecks() {
        guard notifiesChecks else { return }
        checksExpected = checksExpected.filter { $0.value > Date() }
        for path in Set(checkWatch.repositories).union(checksExpected.keys)
        where repos.contains(where: { $0.path == path }) { updateChecks(path) }
    }

    func lookForChecks() {
        guard notifiesChecks, isGitHub, let path = repo?.path,
            Date().timeIntervalSince(lastCheckLook[path] ?? .distantPast) > Timing.checkLookup
        else { return }
        updateChecks(path)
    }

    func updateChecks(_ path: String) {
        lastCheckLook[path] = Date()
        Task {
            guard let list = try? await Git(path).pullRequests() else { return }
            await received(list, for: path)
        }
    }

    func received(_ list: [PullRequest], for path: String) async {
        if repo?.path == path, pullRequests != list { pullRequests = list }
        guard notifiesChecks, !list.isEmpty else { return }
        if gitHubLogin == nil { gitHubLogin = try? await Git.gitHubLogin() }
        guard let login = gitHubLogin else { return }
        let wasIdle = checkWatch.repositories.isEmpty
        let done = checkWatch.update(path, list, author: login)
        if wasIdle, !checkWatch.repositories.isEmpty { CheckNotifier.shared.askPermission() }
        for p in done { CheckNotifier.shared.finished(p, in: (path as NSString).lastPathComponent) }
    }
}
