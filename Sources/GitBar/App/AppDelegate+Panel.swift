import AppKit

extension AppDelegate {
    func show() {
        guard let button = item.button, let win = button.window else { return }
        let anchor = win.convertToScreen(button.convert(button.bounds, to: nil))
        let area = (win.screen ?? NSScreen.main ?? NSScreen.screens[0]).visibleFrame
        var size = panel.frame.size
        size.width = min(size.width, area.width - 16)
        size.height = min(size.height, area.height - 12)
        let x = min(max(anchor.midX - size.width / 2, area.minX + 8), area.maxX - size.width - 8)
        let top = min(anchor.minY, area.maxY) - 5
        panel.setFrame(
            NSRect(x: x, y: top - size.height, width: size.width, height: size.height),
            display: true
        )
        NSApp.unhideWithoutActivation()
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        item.button?.highlight(true)
        store.panelVisible = true
    }

    func hide() {
        panel.orderOut(nil)
        item.button?.highlight(false)
        if NSApp.isActive { NSApp.hide(nil) }
        store.panelVisible = false
    }

    func hideUnlessPinned() {
        guard panel.isVisible, !store.pinned, !store.choosingFile else { return }
        hide()
        autoHidden = Date()
    }

    func windowDidEndLiveResize(_ n: Notification) {
        Preferences.set(panel.frame.width, for: .width)
        Preferences.set(panel.frame.height, for: .height)
    }
}
