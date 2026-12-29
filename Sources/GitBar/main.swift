import AppKit
import Combine
import SwiftUI
import ServiceManagement
import GitCore

final class Panel: NSPanel {
    var onEscape: () -> Void = {}
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    override func cancelOperation(_ sender: Any?) { onEscape() }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    let store = Store()
    private(set) var item: NSStatusItem!
    private(set) var panel: Panel!
    private var monitor: Any?
    private var updates: AnyCancellable?
    private var iconState = ""
    private var autoHidden = Date.distantPast

    func applicationDidFinishLaunching(_ note: Notification) {
        buildMainMenu()
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = StatusIcon.image(dot: false)
        item.button?.imagePosition = .imageLeading
        // objectWillChange fires before the new values are in, hence the hop.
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
        Task { await Shell.loadLoginPath() }
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.hideUnlessPinned() }
        }
        #if DEBUG
        snapshotsIfAsked()
        #endif
        // First launch: show where the app lives.
        if store.repos.isEmpty || CommandLine.arguments.contains("--open") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.show() }
        }
    }

    #if DEBUG
    func snapshotsIfAsked() {
        let a = CommandLine.arguments
        if let i = a.firstIndex(of: "--snapshots"), a.count > i + 1, let v = panel.contentView { show(); runSnapshots(to: a[i + 1], view: v) }
    }
    #endif

    func applicationDidResignActive(_ n: Notification) { hideUnlessPinned() }
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool { show(); return false }

    private func updateIcon() {
        let names = store.waiting.map(\.name), mode = store.menuBarStatus
        let state = mode.rawValue + names.joined(separator: "/")
        guard state != iconState else { return }
        iconState = state
        let n = names.count
        item.button?.image = StatusIcon.image(dot: mode == .dot && n > 0)
        item.button?.title = mode == .count && n > 0 ? " \(n)" : ""
        let list = names.prefix(5).joined(separator: ", ") + (n > 5 ? " and \(n - 5) more" : "")
        item.button?.toolTip = n == 0 ? "GitBar" : "Uncommitted or unpushed: " + list
        item.button?.setAccessibilityLabel(n == 0 ? "GitBar" : "GitBar, \(n) with uncommitted or unpushed work")
    }

    private func buildPanel() {
        let d = UserDefaults.standard
        let size = NSSize(width: max(820, d.double(forKey: "width")), height: max(520, d.double(forKey: "height")))
        panel = Panel(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .resizable, .nonactivatingPanel],
                      backing: .buffered, defer: false)
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.minSize = NSSize(width: 760, height: 460)
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        panel.animationBehavior = .utilityWindow
        panel.delegate = self
        panel.title = "GitBar"
        panel.onEscape = { [weak self] in if self?.store.dismissTop() == false { self?.hide() } }

        let back = NSVisualEffectView()
        back.material = .popover
        back.state = .active
        back.blendingMode = .behindWindow
        let radius: CGFloat = 14
        back.maskImage = {
            let s = radius * 2 + 1
            let i = NSImage(size: NSSize(width: s, height: s), flipped: false) { r in
                NSColor.black.setFill(); NSBezierPath(roundedRect: r, xRadius: radius, yRadius: radius).fill(); return true
            }
            i.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
            i.resizingMode = .stretch
            return i
        }()
        let host = NSHostingView(rootView: RootView().environmentObject(store)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(.primary.opacity(0.12))))
        host.sizingOptions = []
        host.frame = back.bounds
        host.autoresizingMask = [.width, .height]
        back.addSubview(host)
        panel.contentView = back
        panel.setContentSize(size)
    }

    @objc private func clicked() {
        if NSApp.currentEvent?.type == .rightMouseDown || NSApp.currentEvent?.modifierFlags.contains(.control) == true { showMenu() }
        else if panel.isVisible { hide() }
        // The same click may already have closed the panel as a click outside it.
        else if Date().timeIntervalSince(autoHidden) > 0.3 { show() }
    }

    func show() {
        guard let button = item.button, let win = button.window else { return }
        let anchor = win.convertToScreen(button.convert(button.bounds, to: nil))
        let area = (win.screen ?? NSScreen.main ?? NSScreen.screens[0]).visibleFrame
        var size = panel.frame.size
        size.width = min(size.width, area.width - 16)
        size.height = min(size.height, area.height - 12)
        let x = min(max(anchor.midX - size.width / 2, area.minX + 8), area.maxX - size.width - 8)
        let top = min(anchor.minY, area.maxY) - 5
        panel.setFrame(NSRect(x: x, y: top - size.height, width: size.width, height: size.height), display: true)
        NSApp.unhideWithoutActivation()
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        item.button?.highlight(true)
        store.panelVisible = true
    }

    func hide() {
        panel.orderOut(nil)
        item.button?.highlight(false)
        // Hand the keyboard back to the app that was in front.
        if NSApp.isActive { NSApp.hide(nil) }
        store.panelVisible = false
    }

    private func hideUnlessPinned() {
        guard panel.isVisible, !store.pinned, !store.choosingFile else { return }
        hide()
        autoHidden = Date()
    }

    func windowDidEndLiveResize(_ n: Notification) {
        UserDefaults.standard.set(panel.frame.width, forKey: "width")
        UserDefaults.standard.set(panel.frame.height, forKey: "height")
    }

    private func showMenu() {
        let m = NSMenu()
        m.addItem(withTitle: "Open GitBar", action: #selector(openFromMenu), keyEquivalent: "").target = self
        m.addItem(withTitle: "Add Folder…", action: #selector(addFolder), keyEquivalent: "").target = self
        m.addItem(.separator())
        let login = m.addItem(withTitle: "Open at Login", action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        m.addItem(.separator())
        m.addItem(withTitle: "Quit GitBar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        guard let b = item.button else { return }
        m.popUp(positioning: nil, at: NSPoint(x: 0, y: b.bounds.maxY + 5), in: b)
    }
    @objc private func openFromMenu() { show() }
    @objc private func addFolder() { show(); store.chooseFolder() }
    @objc private func toggleLogin() { store.toggleLogin(); if store.error != nil { show() } }

    /// Never visible, but it routes ⌘C, ⌘V, ⌘Z and friends to text fields.
    private func buildMainMenu() {
        let main = NSMenu(), edit = NSMenu(title: "Edit"), appMenu = NSMenu()
        appMenu.addItem(withTitle: "Quit GitBar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        for sub in [appMenu, edit] { let i = NSMenuItem(); i.submenu = sub; main.addItem(i) }
        NSApp.mainMenu = main
    }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    withExtendedLifetime(delegate) { app.run() }
}
