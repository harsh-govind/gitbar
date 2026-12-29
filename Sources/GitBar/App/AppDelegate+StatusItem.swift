import AppKit

extension AppDelegate {
    func updateIcon() {
        let names = store.waiting.map(\.name)
        let mode = store.menuBarStatus
        let state = mode.rawValue + names.joined(separator: "/")
        guard state != iconState else { return }
        iconState = state
        let n = names.count
        item.button?.image = StatusIcon.image(dot: mode == .dot && n > 0)
        item.button?.title = mode == .count && n > 0 ? " \(n)" : ""
        let list = names.prefix(5).joined(separator: ", ") + (n > 5 ? " and \(n - 5) more" : "")
        item.button?.toolTip = n == 0 ? "GitBar" : "Uncommitted or unpushed: " + list
        item.button?.setAccessibilityLabel(
            n == 0 ? "GitBar" : "GitBar, \(n) with uncommitted or unpushed work"
        )
    }

    @objc func clicked() {
        if NSApp.currentEvent?.type == .rightMouseDown
            || NSApp.currentEvent?.modifierFlags.contains(.control) == true
        {
            showMenu()
        } else if panel.isVisible {
            hide()
        } else if Date().timeIntervalSince(autoHidden) > Timing.reopenGuard {
            show()
        }
    }
}
