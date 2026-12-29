#if DEBUG
    import GitCore

    extension SnapshotRunner {
        func captureActions() async {
            await captureCommit()
            await captureTidy()
            await captureConflict()
        }

        private func captureCommit() async {
            store.partial = [:]
            store.excluded = []
            store.summary = "Show a week of weather"
            store.commitChanges()
            await capture("committed")
            store.tab = .history
            await capture("history")
        }

        private func captureTidy() async {
            let commits = store.tidyCommits
            store.sheet = .tidy(commits, squash: commits.first?.sha)
            await capture("tidy")
            guard commits.count == 3 else { return }
            let group = RewriteGroup(
                commits: [commits[1].sha, commits[0].sha],
                message: "Show a week, with units"
            )
            store.tidy(onto: commits[2].sha, [group])
            await capture("tidied")
            print("after tidy:", store.commits.map(\.subject))
            store.undoTidy()
            await capture("undone")
            print("after undo:", store.commits.map(\.subject))
        }

        private func captureConflict() async {
            if let branch = store.branches.first(where: { $0.name == "feature/units" }) {
                store.integrate(branch, .merge)
            }
            await capture("conflict")
            store.askAbort()
            await capture("confirm")
        }
    }
#endif
