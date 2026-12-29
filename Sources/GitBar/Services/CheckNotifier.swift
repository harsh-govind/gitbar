import AppKit
import GitCore
import UserNotifications

@MainActor
final class CheckNotifier: NSObject, UNUserNotificationCenterDelegate {
    static let shared = CheckNotifier()
    private lazy var center: UNUserNotificationCenter? = {
        guard Bundle.main.bundleIdentifier != nil, Bundle.main.bundlePath.hasSuffix(".app") else {
            return nil
        }
        let c = UNUserNotificationCenter.current()
        c.delegate = self
        return c
    }()

    func start() { _ = center }
    func askPermission() { center?.requestAuthorization(options: [.alert, .sound]) { _, _ in } }

    func finished(_ p: PullRequest, in repo: String) {
        let n = UNMutableNotificationContent()
        n.title = p.checks.state == .failed ? "Checks failed" : "Checks passed"
        n.subtitle = "\(repo) #\(p.number)"
        n.body =
            p.checks.failed.isEmpty
            ? p.title : p.title + "\n" + p.checks.failed.joined(separator: ", ")
        n.sound = .default
        n.userInfo = ["url": p.url]
        center?.add(UNNotificationRequest(identifier: p.url, content: n, trigger: nil))
    }

    nonisolated func userNotificationCenter(
        _ c: UNUserNotificationCenter,
        willPresent n: UNNotification
    ) async -> UNNotificationPresentationOptions { [.banner, .sound] }
    nonisolated func userNotificationCenter(
        _ c: UNUserNotificationCenter,
        didReceive r: UNNotificationResponse
    ) async {
        guard let s = r.notification.request.content.userInfo["url"] as? String,
            let u = URL(string: s), u.scheme == "https"
        else { return }
        await MainActor.run { _ = NSWorkspace.shared.open(u) }
    }
}
