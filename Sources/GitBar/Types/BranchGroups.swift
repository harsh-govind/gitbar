import GitCore

struct BranchGroups {
    let main: [Branch]
    let recent: [Branch]
    let others: [Branch]
    let remotes: [Branch]

    var first: Branch? { (main + recent + others).first ?? remotes.first }
    var isEmpty: Bool { first == nil }

    @MainActor
    init(_ store: Store, matching query: String) {
        let matches = store.branches.filter {
            query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)
        }
        let locals = matches.filter { !$0.isRemote }
        let localNames = Set(store.branches.filter { !$0.isRemote }.map(\.name))
        let main = locals.filter { $0.name == store.defaultBranch }
        let recent = store.recent
            .compactMap { name in locals.first { $0.name == name && !$0.isHead } }
            .filter { !main.contains($0) }
            .prefix(Limits.recentBranches)

        self.main = main
        self.recent = Array(recent)
        others = locals.filter { !main.contains($0) && !recent.contains($0) }
        remotes = matches.filter { $0.isRemote && !localNames.contains($0.shortName) }
    }
}
