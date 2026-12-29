import GitCore

extension Store {
    var tidyCommits: [Commit] {
        guard historyRef == nil, operation == nil, status.branch != nil,
            commits.first?.sha == status.oid
        else { return [] }
        return Array(
            commits.prefix { unpushed.contains($0.sha) && $0.parents.count < 2 }.prefix(
                Limits.tidyCommits
            )
        )
    }

    func tidy(onto base: String?, _ groups: [RewriteGroup]) {
        perform("Rewriting commits") { g in
            let r = try await g.rewrite(onto: base, groups)
            self.rewritten = r.canUndo ? r : nil
            self.commitIDs = []
            self.say(
                r.outcome == .conflicts ? "Resolve the conflicts to continue" : "Commits updated"
            )
            if r.outcome == .conflicts { self.tab = .changes }
        }
    }
    func undoTidy() {
        guard let r = rewritten else { return }
        perform("Undoing") {
            try await $0.undoRewrite(r)
            self.rewritten = nil
            self.commitIDs = []
            self.say("Commits are back as they were")
        }
    }
}
