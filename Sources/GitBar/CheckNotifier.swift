import AppKit
import UserNotifications
import GitCore

@MainActor
final class CheckNotifier: NSObject, UNUserNotificationCenterDelegate {
    static let shared = CheckNotifier()
    /// The notification center only works from an app bundle.
    private lazy var center: UNUserNotificationCenter? = {
        guard Bundle.main.bundleIdentifier != nil, Bundle.main.bundlePath.hasSuffix(".app") else { return nil }
        let c = UNUserNotificationCenter.current()
        c.delegate = self
        return c
    }()

    func start() { _ = center }
    /// Asked for only once there is something to wait for.
    func askPermission() { center?.requestAuthorization(options: [.alert, .sound]) { _, _ in } }

    func finished(_ p: PullRequest, in repo: String) {
        let n = UNMutableNotificationContent()
        n.title = p.checks.state == .failed ? "Checks failed" : "Checks passed"
        n.subtitle = "\(repo) #\(p.number)"
        n.body = p.checks.failed.isEmpty ? p.title : p.title + "\n" + p.checks.failed.joined(separator: ", ")
        n.sound = .default
        n.userInfo = ["url": p.url]
        center?.add(UNNotificationRequest(identifier: p.url, content: n, trigger: nil))
    }

    nonisolated func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent n: UNNotification) async -> UNNotificationPresentationOptions { [.banner, .sound] }
    nonisolated func userNotificationCenter(_ c: UNUserNotificationCenter, didReceive r: UNNotificationResponse) async {
        guard let s = r.notification.request.content.userInfo["url"] as? String, let u = URL(string: s), u.scheme == "https" else { return }
        await MainActor.run { _ = NSWorkspace.shared.open(u) }
    }
}

extension Store {
    /// Runs every minute, but only asks GitHub about repositories with checks running, or just after a push.
    func pollChecks() {
        guard notifiesChecks else { return }
        checksExpected = checksExpected.filter { $0.value > Date() }
        for path in Set(checkWatch.repositories).union(checksExpected.keys) where repos.contains(where: { $0.path == path }) { updateChecks(path) }
    }

    /// Looks for running checks when a repository is opened, at most every 10 minutes.
    func lookForChecks() {
        guard notifiesChecks, isGitHub, let path = repo?.path, Date().timeIntervalSince(lastCheckLook[path] ?? .distantPast) > 600 else { return }
        updateChecks(path)
    }

    private func updateChecks(_ path: String) {
        lastCheckLook[path] = Date()
        Task {
            // Without gh, or offline, there is simply nothing to report.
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
