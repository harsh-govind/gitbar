#if DEBUG
    import GitCore

    extension SnapshotRunner {
        func captureActions() async {
            await captureCommit()
            await captureTidy()
            await captureComparison()
            await captureConflict()
        }

        private func captureCommit() async {
            store.partial = [:]
            store.excluded = []
            store.summary = "Show a week of weather"
            if let author = CoAuthor(name: "Ada Lovelace", email: "ada@example.com") {
                store.addCoAuthor(author)
            }
            await capture("co-author")
            store.commitChanges()
            await capture("committed")
            store.tab = .history
            await capture("history")
        }

        private func captureTidy() async {
            let commits = store.tidyCommits
            store.commitIDs = Set(commits.prefix(2).map(\.sha))
            await capture("commits-together")
            store.sheet = .tidy(commits, squash: Set(commits.prefix(1).map(\.sha)))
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

        private func captureComparison() async {
            store.showHistory(of: "refs/heads/feature/units")
            await capture("compare-behind")
            store.showScope(.ahead)
            await capture("compare-ahead")
            store.showHistory(of: nil)
        }

        private func captureConflict() async {
            if let branch = store.branches.first(where: { $0.name == "feature/units" }) {
                store.integrate(branch, .merge)
            }
            await capture("conflict")
            if let block = store.conflictFile?.blocks.first { store.choose(.both, for: block) }
            await capture("conflict-chosen")
            store.askAbort()
            await capture("confirm")
            store.sheet = nil
            if let file = store.conflicts.first { store.saveConflict(file) }
            await capture("conflict-resolved")
            print("resolved:", store.conflicts.isEmpty, store.operation?.rawValue ?? "-")
        }
    }
#endif
