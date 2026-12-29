import GitCore

extension Store {
    func saveDrafts() {
        if let repo { drafts[repo.path] = message }
        let texts = drafts.mapValues(\.text).filter { !$0.value.isEmpty }
        Preferences.set(texts, for: .drafts)
    }

    func restoreDrafts() {
        let texts: [String: String] = Preferences.value(.drafts) ?? [:]
        drafts = texts.mapValues(CommitMessage.init(parsing:))
        Preferences.set(nil, for: .drafts)
    }
}
