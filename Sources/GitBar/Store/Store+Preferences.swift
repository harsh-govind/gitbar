import Foundation
import GitCore
import ServiceManagement

extension Store {
    func checkForUpdate(now: Bool = false) {
        guard let version else {
            if now { updateNote = "Development builds don't check" }
            return
        }
        let last: Date = Preferences.value(.lastUpdateCheck) ?? .distantPast
        guard now || (checksUpdates && Date().timeIntervalSince(last) > Timing.updateCheck) else {
            return
        }
        Preferences.set(Date(), for: .lastUpdateCheck)
        if now { updateNote = "Checking…" }
        Task {
            do {
                let new = try await Updates.latest()
                update = Updates.isNewer(new, than: version) ? new : nil
                updateNote = update == nil ? "You have the latest version" : nil
            } catch { if now { updateNote = "Couldn't check: \(error.localizedDescription)" } }
        }
    }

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
