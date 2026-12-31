import GitCore

extension Store {
    var current: Branch? { branches.first(where: \.isHead) }

    var branchLabel: String {
        status.branch ?? operationBranch ?? status.oid.map { "Detached at \($0.prefix(7))" }
            ?? "No branch"
    }

    func switchTo(_ b: Branch) {
        foldout = nil
        guard !b.isHead else { return }
        if let path = b.worktree {
            openWorktree(path, of: b)
            return
        }
        if status.files.isEmpty { checkout(b) } else { sheet = .switching(b) }
    }

    private func openWorktree(_ path: String, of b: Branch) {
        guard Repo(path: path).exists else {
            error =
                "\(b.name) is checked out in \(path), but that folder is missing. If you deleted it, run: git worktree prune"
            return
        }
        error = nil
        register([path])
        say("\(b.name) is checked out in \(Repo(path: path).name)")
    }

    func checkout(_ b: Branch, stashFirst: Bool = false) {
        let locals = branches
        let from = branchLabel
        perform("Switching to \(b.shortName)") { g in
            if stashFirst { try await g.stash(message: "Changes on \(from)") }
            try await g.switchTo(b, locals: locals)
        }
    }

    func createBranch(_ name: String, from: String?) {
        perform("Creating \(name)") { try await $0.createBranch(name, from: from) }
    }

    func integrate(_ b: Branch, _ mode: MergeMode) {
        let into = branchLabel
        perform(mode == .rebase ? "Rebasing" : "Merging") { g in
            switch mode {
            case .merge: self.report(try await g.merge(b.name), "Merged \(b.name) into \(into)")
            case .squash:
                let o = try await g.squashMerge(b.name)
                if o == .conflicts { self.summary = "Squash merge \(b.name)" }
                self.report(o, "Squashed \(b.name) into \(into)")
            case .rebase:
                self.report(try await g.rebase(onto: b.name), "Rebased \(into) onto \(b.name)")
            }
        }
    }

    func continueOperation() {
        guard let op = operation else { return }
        perform("Continuing") {
            self.report(try await $0.continueOperation(op), "\(op.title) finished")
        }
    }

    func askAbort() {
        guard let op = operation else { return }
        sheet = .confirm(
            Confirm(
                title: "Abort \(op.title.lowercased())?",
                message: "Any conflicts you have resolved so far are lost.",
                button: "Abort"
            ) {
                self.perform("Aborting") { try await $0.abort(op) }
            }
        )
    }
}
