import GitCore

extension Store {
    var commit: Commit? { commits.first { $0.sha == commitID } }

    func tabChanged() {
        diff = nil
        diffFile = nil
        if tab == .history, commitID == nil { commitID = commits.first?.sha }
        loadDiff()
    }

    func loadHistory(force: Bool = false) async {
        guard let r = repo else { return }
        if historyRef != nil, comparedBranch?.isHead != false { historyRef = nil }
        let ref = historyRange
        let key =
            ref + (status.oid ?? "")
            + branches.map { $0.ref + "\($0.date.timeIntervalSince1970)" }.joined()
        guard force || key != historyKey else { return }
        let list =
            status.oid == nil && historyRef == nil
            ? []
            : (try? await Git(r.path).log(ref, limit: max(100, min(commits.count, 1000)))) ?? []
        guard repo == r, ref == historyRange else { return }
        historyKey = key
        await loadComparison()
        commits = list
        moreHistory = list.count >= 100
        if commit == nil { commitID = tab == .history ? list.first?.sha : nil }
    }

    func loadMoreHistory() {
        guard moreHistory, !loadingMore, let r = repo else { return }
        loadingMore = true
        let ref = historyRange
        let key = historyKey
        Task {
            let more = (try? await Git(r.path).log(ref, skip: commits.count)) ?? []
            loadingMore = false
            guard repo == r, key == historyKey else { return }
            let have = Set(commits.map(\.sha))
            commits += more.filter { !have.contains($0.sha) }
            moreHistory = more.count == 100
        }
    }

    func loadCommit() {
        commitFiles = []
        commitFile = nil
        guard let c = commit else { return }
        let g = git
        Task {
            let f = (try? await g.files(in: c)) ?? []
            guard commitID == c.sha else { return }
            commitFiles = f
            commitFile = f.first?.path
        }
    }
}
