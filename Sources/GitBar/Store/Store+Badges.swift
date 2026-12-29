import GitCore

extension Store {
    var waiting: [Repo] { repos.filter { badges[$0.path]?.isWaiting == true } }

    func loadBadges() {
        guard !loadingBadges else { return }
        loadingBadges = true
        let paths = repos.filter(\.exists).map(\.path)
        Task {
            defer { loadingBadges = false }
            await withTaskGroup(of: (String, RepoBadge?).self) { group in
                var it = paths.makeIterator()
                func next() {
                    guard let p = it.next() else { return }
                    group.addTask {
                        guard let s = try? await Git(p).status() else { return (p, nil) }
                        return (p, RepoBadge(s))
                    }
                }
                for _ in 0..<Limits.parallelStatus { next() }
                for await (p, b) in group {
                    if badges[p] != b { badges[p] = b }
                    next()
                }
            }
        }
    }
}
