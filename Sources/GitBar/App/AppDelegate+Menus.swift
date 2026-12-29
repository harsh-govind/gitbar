import AppKit
import ServiceManagement

extension AppDelegate {
    func showMenu() {
        let m = NSMenu()
        m.addItem(withTitle: "Open GitBar", action: #selector(openFromMenu), keyEquivalent: "")
            .target = self
        m.addItem(withTitle: "Add Folder…", action: #selector(addFolder), keyEquivalent: "")
            .target = self
        m.addItem(.separator())
        let login = m.addItem(
            withTitle: "Open at Login",
            action: #selector(toggleLogin),
            keyEquivalent: ""
        )
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        m.addItem(.separator())
        m.addItem(
            withTitle: "Quit GitBar",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        guard let b = item.button else { return }
        m.popUp(positioning: nil, at: NSPoint(x: 0, y: b.bounds.maxY + 5), in: b)
    }

    @objc func openFromMenu() { show() }

    @objc func addFolder() {
        show()
        store.chooseFolder()
    }

    @objc func toggleLogin() {
        store.toggleLogin()
        if store.error != nil { show() }
    }

    func buildMainMenu() {
        let main = NSMenu()
        let edit = NSMenu(title: "Edit")
        let appMenu = NSMenu()
        appMenu.addItem(
            withTitle: "Quit GitBar",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(
            withTitle: "Select All",
            action: #selector(NSText.selectAll(_:)),
            keyEquivalent: "a"
        )
        for sub in [appMenu, edit] {
            let i = NSMenuItem()
            i.submenu = sub
            main.addItem(i)
        }
        NSApp.mainMenu = main
    }
}
