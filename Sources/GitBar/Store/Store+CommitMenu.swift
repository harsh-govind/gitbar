import GitCore

extension Store {
    func cherryPick(_ c: Commit) {
        perform("Cherry-picking") {
            self.report(
                try await $0.cherryPick(c),
                "Cherry-picked \(c.short)",
                nothing: "Nothing to apply"
            )
        }
    }

    func revert(_ c: Commit) {
        perform("Reverting") { self.report(try await $0.revert(c), "Reverted \(c.short)") }
    }

    func askReset(_ c: Commit) {
        sheet = .confirm(
            Confirm(
                title: "Reset to \(c.short)?",
                message:
                    "Later commits are removed from \(branchLabel). Their changes stay in your working copy.",
                button: "Reset"
            ) {
                self.perform("Resetting") { try await $0.reset(to: c.sha) }
            }
        )
    }
}
