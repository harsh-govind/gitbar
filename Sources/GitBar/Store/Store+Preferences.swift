import Foundation
import GitCore
import ServiceManagement

extension Store {
    func setShortcut(_ s: Shortcut?) {
        guard HotKey.shared.register(s) else {
            HotKey.shared.register(shortcut)
            say("\(s?.label ?? "") is already used by another app")
            return
        }
        shortcut = s
        Shortcut.saved = s
    }

    func toggleLogin() {
        do {
            if opensAtLogin {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch { self.error = "Couldn't change Open at Login: \(error.localizedDescription)" }
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }
}
