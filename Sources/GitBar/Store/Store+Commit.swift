import GitCore

extension Store {
    var conflicts: [FileChange] { status.files.filter { $0.kind == .conflicted } }

    var commitCount: Int { status.files.filter { !excluded.contains($0.path) }.count }

    var canCommit: Bool {
        busy == nil && operation == nil && conflicts.isEmpty
            && !summary.trimmingCharacters(in: .whitespaces).isEmpty
            && (commitCount > 0 || amending)
    }

    func commitChanges() {
        guard canCommit else { return }
        let files = status.files.filter { !excluded.contains($0.path) }
        let picks = partial.mapValues { ($0.diff, $0.excluded) }
        let message = details.isEmpty ? summary : summary + "\n\n" + details
        let amend = amending
        let r = repo
        perform(amend ? "Amending" : "Committing") { g in
            try await g.commit(message: message, files: files, partial: picks, amend: amend)
            guard self.repo == r else {
                if let r { self.drafts[r.path] = nil }
                return
            }
            self.summary = ""
            self.details = ""
            self.amending = false
            self.partial = [:]
        }
    }

    func startAmend() {
        Task {
            guard let c = try? await git.log(limit: 1).first else { return }
            amending = true
            summary = c.subject
            details = c.body
            tab = .changes
        }
    }

    func stopAmend() {
        amending = false
        summary = ""
        details = ""
    }

    func undoCommit() {
        perform("Undoing commit") { g in
            let parts = try await g.undoCommit().split(separator: "\n", maxSplits: 1).map(
                String.init
            )
            self.summary = parts.first ?? ""
            self.details =
                parts.count > 1 ? parts[1].trimmingCharacters(in: .whitespacesAndNewlines) : ""
            self.tab = .changes
        }
    }

    func askDiscard(_ files: [FileChange]) {
        guard !files.isEmpty else { return }
        guard operation == nil else {
            error =
                "Finish or abort the \(operation!.title.lowercased()) before discarding changes."
            return
        }
        guard !files.contains(where: { $0.kind == .conflicted }) else {
            error = "Resolve the conflicted files first, then discard."
            return
        }
        sheet = .confirm(
            Confirm(
                title: files.count == 1
                    ? "Discard changes to \(files[0].name)?"
                    : "Discard changes to \(files.count) files?",
                message:
                    "Files go back to the last commit. The current versions are moved to the Trash.",
                button: "Discard"
            ) {
                self.perform("Discarding") { try await $0.discard(files) }
            }
        )
    }

    func ignore(_ pattern: String) {
        do { try git.ignore(pattern) } catch { self.error = error.localizedDescription }
        refresh()
    }
}
