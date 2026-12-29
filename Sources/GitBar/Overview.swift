import SwiftUI
import GitCore

extension Store {
    var overviewBusy: Bool { !repoActivity.isEmpty }
    /// Behind its remote with nothing local to combine, so a pull can't need a merge.
    func canFastForward(_ r: Repo) -> Bool { badges[r.path].map { $0.behind > 0 && $0.ahead == 0 && $0.conflicts == 0 } ?? false }

    func openOverview() { foldout = nil; overview = true; repoErrors = [:]; loadBadges() }

    func fetchAll() { runAll(repos.filter(\.exists), "Fetching") { try await $0.fetch() } }
    func pullAll() { pull(repos.filter(canFastForward)) }
    func pull(_ list: [Repo]) { runAll(list, "Pulling") { try await $0.pullFastForward() } }

    /// Runs one action on several repositories, a few at a time. Failures show on their own rows.
    private func runAll(_ list: [Repo], _ label: String, _ work: @escaping @Sendable (Git) async throws -> Void) {
        guard !overviewBusy, busy == nil, !list.isEmpty else { return }
        for r in list { repoActivity[r.path] = label; repoErrors[r.path] = nil }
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
                for _ in 0..<4 { next() }
                for await (path, failure, badge) in group {
                    repoActivity[path] = nil
                    repoErrors[path] = failure
                    if let badge { badges[path] = badge }
                    next()
                }
            }
            let failed = list.filter { repoErrors[$0.path] != nil }.count
            say(failed == 0 ? "Finished \(label.lowercased())" : "\(failed) of \(list.count) failed")
            refresh()
        }
    }
}

struct OverviewView: View {
    @EnvironmentObject var store: Store
    @LocalState private var query = ""

    private var shown: [Repo] { query.isEmpty ? store.repos : store.repos.filter { $0.path.localizedCaseInsensitiveContains(query) } }
    private func needsAttention(_ r: Repo) -> Bool {
        guard r.exists else { return true }
        return store.repoErrors[r.path] != nil || store.badges[r.path].map { $0.isWaiting || $0.behind > 0 } == true
    }

    var body: some View {
        let attention = shown.filter(needsAttention), rest = shown.filter { !needsAttention($0) }
        let behind = store.repos.filter(store.canFastForward).count
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                SearchField(prompt: "Find a repository", text: $query).frame(maxWidth: 260)
                Spacer()
                if store.overviewBusy { ProgressView().controlSize(.small) }
                Button("Fetch all") { store.fetchAll() }
                Button(behind > 0 ? "Pull \(behind)" : "Pull all") { store.pullAll() }.disabled(behind == 0)
                    .help("Updates repositories that are behind and have no commits of their own to combine")
            }.disabled(store.overviewBusy || store.busy != nil).padding(.horizontal, 14).padding(.vertical, 10)
            Divider()
            ScrollView {
                LazyVStack(spacing: 1) {
                    if attention.isEmpty && !rest.isEmpty && query.isEmpty {
                        Label("Everything is committed, pushed and up to date.", systemImage: "checkmark.circle").foregroundStyle(.secondary).padding(20)
                    }
                    if !attention.isEmpty { SectionTitle("Needs attention"); ForEach(attention) { OverviewRow(repo: $0) } }
                    if !rest.isEmpty { SectionTitle("Up to date"); ForEach(rest) { OverviewRow(repo: $0) } }
                    if shown.isEmpty { Text("No matches").foregroundStyle(.secondary).padding(30) }
                }.padding(.horizontal, 8).padding(.bottom, 12)
            }
        }
    }
}

struct OverviewRow: View {
    @EnvironmentObject var store: Store
    let repo: Repo

    var body: some View {
        let b = store.badges[repo.path] ?? RepoBadge()
        HStack(spacing: 4) {
            Row(action: { store.select(repo) }) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            Text(repo.name).fontWeight(.medium).lineLimit(1)
                            if let n = b.branch { Label(n, systemImage: "arrow.triangle.branch").font(.caption).foregroundStyle(.secondary).lineLimit(1) }
                        }
                        if let e = store.repoErrors[repo.path] { Text(e).font(.caption).foregroundStyle(.orange).lineLimit(2).help(e) }
                        else if !repo.exists { Text("Folder not found").font(.caption).foregroundStyle(.orange) }
                    }
                    Spacer(minLength: 8)
                    if let a = store.repoActivity[repo.path] { Text(a + "…").font(.callout).foregroundStyle(.secondary) }
                    else { Text(summary(b)).font(.callout.monospacedDigit()).foregroundStyle(.secondary).lineLimit(1) }
                }
            }
            if store.canFastForward(repo) {
                Button("Pull") { store.pull([repo]) }.disabled(store.overviewBusy || store.busy != nil).padding(.trailing, 6)
            }
        }
        .contextMenu {
            Button("Show in Finder") { store.reveal(in: repo) }
            Button("Copy path") { store.copy(repo.path) }
            Divider()
            Button("Remove from list") { store.remove(repo) }
        }
    }

    private func summary(_ b: RepoBadge) -> String {
        [b.conflicts > 0 ? "\(b.conflicts) in conflict" : nil,
         b.changes > 0 ? "\(b.changes) changed" : nil,
         b.ahead > 0 ? "\(b.ahead) to push" : nil,
         b.behind > 0 ? "\(b.behind) to pull" : nil].compactMap { $0 }.joined(separator: " · ")
    }
}
