import Foundation
import GitCore

extension Store {
    static let updateLabel = "Updating GitBar"
    var isUpdating: Bool { busy == Self.updateLabel }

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
                let latest = try await Updates.latest(from: UpdateFeed.url)
                let isNewer = Version(latest.version) > Version(version)
                update = isNewer ? latest : nil
                updateNote = isNewer ? nil : "You have the latest version"
            } catch { if now { updateNote = "Couldn't check: \(error.localizedDescription)" } }
        }
    }

    func installUpdate() {
        guard let update, let current = AppBundle(Bundle.main.bundleURL) else { return }
        perform(Self.updateLabel) { _ in
            try current.checkReplaceable()
            let folder = try FileManager.default.url(
                for: .itemReplacementDirectory,
                in: .userDomainMask,
                appropriateFor: current.url,
                create: true
            )
            defer { try? FileManager.default.removeItem(at: folder) }
            let download = UpdateDownload(update, folder: folder)
            let archive = try await download.fetch(from: UpdateFeed.url) { fraction in
                Task { @MainActor in self.progress = "Downloading \(Int(fraction * 100))%" }
            }
            self.progress = "Installing…"
            let new = try await download.unpack(archive, replacing: current)
            try current.replace(with: new)
            self.saveDrafts()
            try Relauncher.relaunch(current.url)
        }
    }
}
