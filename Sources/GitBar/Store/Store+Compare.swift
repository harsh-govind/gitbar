import GitCore

extension Store {
    var comparedBranch: Branch? { branches.first { $0.ref == historyRef } }
    var historyRange: String { historyScope.range(for: historyRef) }
    var showsCurrentBranch: Bool { historyRef == nil || historyScope == .ahead }

    func showHistory(of ref: String?, scope: HistoryScope = .behind) {
        historyRef = ref
        historyScope = scope
        comparison = nil
        reloadHistory()
    }

    func showScope(_ scope: HistoryScope) {
        guard scope != historyScope else { return }
        historyScope = scope
        reloadHistory()
    }

    func loadComparison() async {
        guard let ref = historyRef, status.oid != nil else {
            comparison = nil
            return
        }
        let loaded = try? await git.compare(with: ref)
        if ref == historyRef { comparison = loaded }
    }

    private func reloadHistory() {
        commits = []
        commitIDs = []
        Task { await loadHistory(force: true) }
    }
}
