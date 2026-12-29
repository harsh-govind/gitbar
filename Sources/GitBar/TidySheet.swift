import SwiftUI
import GitCore

extension Store {
    /// Newest commits that exist only here, down to the first merge.
    var tidyCommits: [Commit] {
        guard historyRef == nil, operation == nil, status.branch != nil, commits.first?.sha == status.oid else { return [] }
        return Array(commits.prefix { unpushed.contains($0.sha) && $0.parents.count < 2 }.prefix(50))
    }

    func tidy(onto base: String?, _ groups: [RewriteGroup]) {
        perform("Rewriting commits") { g in
            let r = try await g.rewrite(onto: base, groups)
            self.rewritten = r.canUndo ? r : nil
            self.commitID = nil
            self.say(r.outcome == .conflicts ? "Resolve the conflicts to continue" : "Commits updated")
            if r.outcome == .conflicts { self.tab = .changes }
        }
    }
    func undoTidy() {
        guard let r = rewritten else { return }
        perform("Undoing") { try await $0.undoRewrite(r); self.rewritten = nil; self.commitID = nil; self.say("Commits are back as they were") }
    }
}

struct TidySheet: View {
    struct Item: Identifiable, Equatable {
        let commit: Commit
        var subject: String
        var squash = false
        var id: String { commit.sha }
    }

    @EnvironmentObject var store: Store
    let commits: [Commit], squash: String?
    @LocalState private var items: [Item] = []

    var body: some View {
        SheetBody(title: "Tidy up commits", message: "These commits are only on this Mac. Drag to reorder, edit a message, or squash a commit into the one below it.") {
            List {
                ForEach($items) { $item in row($item) }
                    .onMove { items.move(fromOffsets: $0, toOffset: $1); settle() }
            }
            .listStyle(.plain).scrollContentBackground(.hidden).frame(height: min(320, CGFloat(max(2, items.count)) * 42 + 8))
            .background(.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 8))
            Text(result).font(.callout).foregroundStyle(.secondary)
        } actions: {
            Button("Apply") { store.tidy(onto: commits.last?.parents.first, groups) }
                .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction).disabled(!isChanged || hasBlank)
        }
        .onAppear { items = commits.map { Item(commit: $0, subject: $0.subject, squash: $0.sha == squash) }; settle() }
    }

    private func row(_ item: Binding<Item>) -> some View {
        let i = items.firstIndex { $0.id == item.wrappedValue.id } ?? 0
        let on = item.wrappedValue.squash
        return HStack(spacing: 8) {
            Image(systemName: on ? "arrow.turn.right.down" : "line.3.horizontal").foregroundStyle(.secondary).frame(width: 16)
            if on { Text(item.wrappedValue.subject).foregroundStyle(.secondary).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading) }
            else { TextField("Summary", text: item.subject).textFieldStyle(.plain).accessibilityLabel("Message of \(item.wrappedValue.commit.short)") }
            Button(on ? "Keep" : "Squash") { items[i].squash.toggle() }.controlSize(.small).disabled(i == items.count - 1)
                .help(on ? "Keep this as its own commit" : "Combine with the commit below")
            Button { swap(i, i - 1) } label: { Image(systemName: "chevron.up") }.disabled(i == 0).accessibilityLabel("Move up")
            Button { swap(i, i + 1) } label: { Image(systemName: "chevron.down") }.disabled(i >= items.count - 1).accessibilityLabel("Move down")
        }
        .buttonStyle(.borderless).frame(height: 32).listRowSeparator(.hidden)
    }

    private func swap(_ a: Int, _ b: Int) {
        guard items.indices.contains(a), items.indices.contains(b) else { return }
        items.swapAt(a, b); settle()
    }
    /// The oldest commit has nothing below it to join.
    private func settle() { if let l = items.indices.last { items[l].squash = false } }

    private var isChanged: Bool { items.map(\.id) != commits.map(\.sha) || items.contains { $0.squash || $0.subject != $0.commit.subject } }
    private var hasBlank: Bool { items.contains { !$0.squash && $0.subject.trimmingCharacters(in: .whitespaces).isEmpty } }
    private var result: String {
        let n = groups.count
        return isChanged ? "\(commits.count) \(commits.count == 1 ? "commit becomes" : "commits become") \(n). Your files stay the same." : "Newest first."
    }

    /// Oldest first, as git replays them.
    private var groups: [RewriteGroup] {
        var out: [[Item]] = []
        for item in items.reversed() { if item.squash, !out.isEmpty { out[out.count - 1].append(item) } else { out.append([item]) } }
        return out.map { g in
            let first = g[0], subject = first.subject.trimmingCharacters(in: .whitespaces)
            guard g.count > 1 || subject != first.commit.subject else { return RewriteGroup(commits: [first.id]) }
            let rest = g.dropFirst().map { [$0.commit.subject, $0.commit.body].filter { !$0.isEmpty }.joined(separator: "\n\n") }
            return RewriteGroup(commits: g.map(\.id), message: ([subject, first.commit.body] + rest).filter { !$0.isEmpty }.joined(separator: "\n\n"))
        }
    }
}
