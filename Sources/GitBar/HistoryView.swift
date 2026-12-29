import SwiftUI
import GitCore

struct HistoryList: View {
    @EnvironmentObject var store: Store

    var body: some View {
        VStack(spacing: 0) {
            Picker("Branch", selection: Binding(get: { store.historyRef ?? "" }, set: { store.showHistory(of: $0.isEmpty ? nil : $0) })) {
                Text("\(store.branchLabel) (current)").tag("")
                Divider()
                ForEach(store.branches.filter { !$0.isHead }) { Text($0.name).tag($0.ref) }
            }.labelsHidden().padding(.horizontal, 12).padding(.vertical, 8)
            Divider()
            if let r = store.rewritten, r.after == store.status.oid, store.historyRef == nil {
                strip { Text("Commits updated").foregroundStyle(.secondary); Spacer(); Button("Undo") { store.undoTidy() } }
            } else if store.tidyCommits.count > 1 {
                strip {
                    Text("\(store.tidyCommits.count) local commits").foregroundStyle(.secondary)
                    Spacer()
                    Button("Tidy up…") { store.sheet = .tidy(store.tidyCommits, squash: nil) }
                }
            }
            List(selection: $store.commitID) {
                ForEach(store.commits) { c in
                    row(c).tag(c.sha).listRowSeparator(.hidden)
                        .onAppear { if c.sha == store.commits.last?.sha { store.loadMoreHistory() } }
                }
            }
            .listStyle(.plain).scrollContentBackground(.hidden)
            .contextMenu(forSelectionType: String.self) { ids in
                if let c = store.commits.first(where: { ids.contains($0.sha) }) { menu(c) }
            }
            .overlay { if store.commits.isEmpty { Text("No commits yet").foregroundStyle(.secondary) } }
        }
    }

    private func strip<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        VStack(spacing: 0) {
            HStack { content() }.font(.caption).buttonStyle(.link).padding(.horizontal, 14).frame(height: 28).disabled(store.busy != nil)
            Divider()
        }
    }

    private func row(_ c: Commit) -> some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                Text(c.subject.isEmpty ? "(no message)" : c.subject).lineLimit(1)
                Text("\(c.author) · \(c.date.formatted(.relative(presentation: .named)))").font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 2)
            if let t = c.tags.first { TagLabel(text: t) }
            if store.historyRef == nil, store.unpushed.contains(c.sha) {
                Image(systemName: "arrow.up").font(.caption).foregroundStyle(.secondary).help("Not pushed yet").accessibilityLabel("Not pushed")
            }
        }.padding(.vertical, 4)
    }

    @ViewBuilder private func menu(_ c: Commit) -> some View {
        let onCurrent = store.historyRef == nil
        if onCurrent {
            let tidy = store.tidyCommits
            if tidy.contains(c) {
                Button("Edit message…") { store.sheet = .tidy(tidy, squash: nil) }
                if c != tidy.last { Button("Squash into the commit below…") { store.sheet = .tidy(tidy, squash: c.sha) } }
            }
            if c.sha == store.status.oid {
                Button("Amend…") { store.startAmend() }
                if store.unpushed.contains(c.sha) { Button("Undo commit") { store.undoCommit() } }
            } else { Button("Reset to this commit…") { store.askReset(c) } }
            Button("Revert changes in this commit") { store.revert(c) }
        } else { Button("Cherry-pick onto \(store.branchLabel)") { store.cherryPick(c) } }
        Divider()
        Button("New branch from here…") { store.sheet = .newBranch(from: c.sha, label: c.short) }
        Button("Check out this commit") { store.perform("Checking out \(c.short)") { try await $0.checkoutCommit(c.sha) } }
        Button("Create tag…") { store.sheet = .tag(c) }
        ForEach(c.tags, id: \.self) { t in Button("Delete tag \(t)") { store.perform("Deleting tag") { try await $0.deleteTag(t) } } }
        Divider()
        Button("Copy SHA") { store.copy(c.sha) }
        if store.isGitHub { Button("View on GitHub") { store.openWeb("/commit/\(c.sha)") } }
    }
}

struct TagLabel: View {
    let text: String
    var body: some View {
        Text(text).font(.caption2).lineLimit(1).padding(.horizontal, 6).padding(.vertical, 1).background(.primary.opacity(0.09), in: Capsule())
    }
}

struct CommitDetail: View {
    @EnvironmentObject var store: Store
    var body: some View {
        if let c = store.commit {
            VStack(spacing: 0) {
                header(c)
                Divider()
                HStack(spacing: 0) {
                    List(selection: $store.commitFile) {
                        ForEach(store.commitFiles) { f in
                            HStack(spacing: 6) { PathLabel(file: f); Spacer(minLength: 4); KindIcon(kind: f.kind) }.tag(f.path).listRowSeparator(.hidden)
                        }
                    }
                    .listStyle(.plain).scrollContentBackground(.hidden).environment(\.defaultMinListRowHeight, 26).frame(width: 190)
                    .contextMenu(forSelectionType: String.self) { p in
                        if let p = p.first {
                            if let e = store.editor { Button("Open in \(e.name)") { store.openInEditor(p) } }
                            Button("Copy path") { store.copy(p) }
                        }
                    }
                    Divider()
                    if let f = store.diffFile, let d = store.diff {
                        VStack(spacing: 0) { DiffHeader(file: f, diff: d); DiffBody(file: f, diff: d, commit: c).id(c.sha + f.path) }
                    } else { Color.clear }
                }
            }
        } else { Empty(icon: "clock", title: "No commit selected", text: "") }
    }

    private func header(_ c: Commit) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(c.subject).font(.headline).textSelection(.enabled).lineLimit(3)
            if !c.body.isEmpty {
                ScrollView { Text(c.body).font(.callout).foregroundStyle(.secondary).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading) }
                    .frame(maxHeight: 80).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 12) {
                Text(c.author).help(c.email)
                Text(c.date.formatted(date: .abbreviated, time: .shortened))
                Button { store.copy(c.sha) } label: { Label(c.short, systemImage: "doc.on.doc").monospaced() }.buttonStyle(.plain).help("Copy SHA")
                Text("\(store.commitFiles.count) \(store.commitFiles.count == 1 ? "file" : "files")")
                ForEach(c.tags, id: \.self) { TagLabel(text: $0) }
            }.font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(14)
    }
}
