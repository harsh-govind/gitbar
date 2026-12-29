import AppKit
import Combine
import GitCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    let store = Store()
    var item: NSStatusItem!
    var panel: Panel!
    var monitor: Any?
    var updates: AnyCancellable?
    var iconState = ""
    var autoHidden = Date.distantPast

    func applicationDidFinishLaunching(_ note: Notification) {
        buildMainMenu()
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = StatusIcon.image(dot: false)
        item.button?.imagePosition = .imageLeading
        updates = store.objectWillChange.debounce(for: .milliseconds(200), scheduler: RunLoop.main)
            .sink { [weak self] in MainActor.assumeIsolated { self?.updateIcon() } }
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])
        buildPanel()

        CheckNotifier.shared.start()
        HotKey.shared.action = { [weak self] in
            guard let self else { return }
            if panel.isVisible && panel.isKeyWindow { hide() } else { show() }
        }
        HotKey.shared.register(store.shortcut)
        store.hidePanel = { [weak self] in self?.hide() }
        Task { await SearchPath.loadFromLoginShell() }
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) {
            [weak self] _ in
            MainActor.assumeIsolated { self?.hideUnlessPinned() }
        }
        #if DEBUG
            SnapshotRunner.startIfAsked(self)
            UpdateRunner.startIfAsked(store)
        #endif
        let isUpdated = CommandLine.arguments.contains(Relauncher.flag)
        if isUpdated { store.say("GitBar is updated to \(store.version ?? "the latest version")") }
        if store.repos.isEmpty || isUpdated || CommandLine.arguments.contains("--open") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.show() }
        }
    }

    func applicationDidResignActive(_ n: Notification) { hideUnlessPinned() }

    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool {
        show()
        return false
    }
}
