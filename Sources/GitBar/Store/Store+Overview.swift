import GitCore

extension Store {
    var overviewBusy: Bool { !repoActivity.isEmpty }
    func canFastForward(_ r: Repo) -> Bool {
        badges[r.path].map { $0.behind > 0 && $0.ahead == 0 && $0.conflicts == 0 } ?? false
    }

    func openOverview() {
        foldout = nil
        overview = true
        repoErrors = [:]
        loadBadges()
    }

    func fetchAll() { runAll(repos.filter(\.exists), "Fetching") { try await $0.fetch() } }
    func pullAll() { pull(repos.filter(canFastForward)) }
    func pull(_ list: [Repo]) { runAll(list, "Pulling") { try await $0.pullFastForward() } }

    func runAll(
        _ list: [Repo],
        _ label: String,
        _ work: @escaping @Sendable (Git) async throws -> Void
    ) {
        guard !overviewBusy, busy == nil, !list.isEmpty else { return }
        for r in list {
            repoActivity[r.path] = label
            repoErrors[r.path] = nil
        }
        Task {
            await withTaskGroup(of: (String, String?, RepoBadge?).self) { group in
                var it = list.makeIterator()
                func next() {
                    guard let r = it.next() else { return }
                    group.addTask {
                        let g = Git(r.path)
                        var failure: String?
                        do { try await work(g) } catch { failure = error.localizedDescription }
                        return (r.path, failure, (try? await g.status()).map(RepoBadge.init))
                    }
                }
                for _ in 0..<Limits.parallelSync { next() }
                for await (path, failure, badge) in group {
                    repoActivity[path] = nil
                    repoErrors[path] = failure
                    if let badge { badges[path] = badge }
                    next()
                }
            }
            let failed = list.filter { repoErrors[$0.path] != nil }.count
            say(
                failed == 0 ? "Finished \(label.lowercased())" : "\(failed) of \(list.count) failed"
            )
            refresh()
        }
    }
}
