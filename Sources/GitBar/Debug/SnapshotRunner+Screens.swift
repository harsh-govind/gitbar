#if DEBUG
    import Foundation
    import GitCore

    extension SnapshotRunner {
        func captureScreens() async {
            await captureSettings()
            await captureOverview()
            await capturePullRequests()
            await captureDiffs()
            await captureFoldoutsAndSheets()
        }

        private func captureSettings() async {
            print("latest release:", (try? await Updates.latest())?.version ?? "failed")
            store.update = UpdateManifest(version: "9.9.9", sha256: "", signature: "")
            store.sheet = .appSettings
            await capture("settings")
            store.update = nil
            store.sheet = nil
        }

        private func captureOverview() async {
            store.openOverview()
            store.fetchAll()
            await capture("overview")
            store.pullAll()
            await capture("overview-pulled")
            store.overview = false
        }

        private func capturePullRequests() async {
            store.webURL = URL(string: "https://github.com/demo/demo")
            store.foldout = .branches
            store.showsPullRequests = true
            await pause(2000)
            store.pullRequestError = nil
            store.pullRequests = DemoPullRequests.list
            await capture("pull-requests")
            store.webURL = nil
            store.showsPullRequests = false
            store.foldout = nil
        }

        private func captureDiffs() async {
            store.selection = ["src/forecast.js"]
            await capture("changes")
            if let line = store.diff?.lines.first(where: { $0.kind == .add }) {
                store.toggle(lines: [line.id])
            }
            await capture("partial")
            store.sideBySide = true
            await capture("side-by-side")
            store.sideBySide = false
            store.hidesWhitespace = true
            await capture("whitespace-hidden")
            store.hidesWhitespace = false
            await pause(500)
            store.expandDiff(hunk: 0)
            await capture("expanded")
        }

        private func captureFoldoutsAndSheets() async {
            store.foldout = .repos
            await capture("repositories")
            store.foldout = .branches
            await capture("branches")
            store.foldout = nil
            store.sheet = .merge(.merge)
            await capture("merge")
            store.sheet = .clone
            await capture("clone")
            store.sheet = nil
        }
    }
#endif
