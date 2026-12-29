import GitCore

extension Store {
    var ourSideName: String { operation == .rebase ? "Target branch" : "Current" }
    var theirSideName: String { operation == .rebase ? "My commit" : "Incoming" }

    func loadConflict(_ file: FileChange?) {
        let loaded = file?.kind == .conflicted ? file.flatMap { git.conflictFile($0.path) } : nil
        guard loaded != conflictFile else { return }
        conflictFile = loaded
        conflictChoices = [:]
    }

    func choose(_ choice: ConflictChoice, for block: ConflictBlock) {
        conflictChoices[block.id] = conflictChoices[block.id] == choice ? nil : choice
    }

    func saveConflict(_ file: FileChange) {
        guard let shown = conflictFile, !conflictChoices.isEmpty else { return }
        let choices = conflictChoices
        let isComplete = choices.count == shown.blocks.count
        perform("Resolving") {
            try await $0.resolve(file.path, shown: shown, choices: choices)
            self.say(isComplete ? "\(file.name) is resolved" : "Saved. Some conflicts are left")
        }
    }
}
