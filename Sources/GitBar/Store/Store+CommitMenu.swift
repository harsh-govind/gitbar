import GitCore

extension Store {
    func cherryPick(_ picked: [Commit]) {
        let name = picked.count == 1 ? picked[0].short : "\(picked.count) commits"
        perform("Cherry-picking") {
            self.report(
                try await $0.cherryPick(picked.reversed()),
                "Cherry-picked \(name)",
                nothing: "Those changes are already here"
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
