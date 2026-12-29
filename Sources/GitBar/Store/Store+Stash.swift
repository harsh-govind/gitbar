import GitCore

extension Store {
    func stashAll() {
        let n = branchLabel
        perform("Stashing") {
            try await $0.stash(message: "Changes on \(n)")
            self.say("Changes stashed")
        }
    }

    func restore(_ s: Stash) {
        perform("Restoring stash") { self.report(try await $0.popStash(s), "Stash restored") }
    }

    func askDrop(_ s: Stash) {
        sheet = .confirm(
            Confirm(
                title: "Discard this stash?",
                message: "“\(s.message)” is deleted for good.",
                button: "Discard"
            ) {
                self.perform("Discarding stash") { try await $0.dropStash(s) }
            }
        )
    }
}
