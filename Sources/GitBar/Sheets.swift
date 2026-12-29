import SwiftUI
import GitCore

struct SheetHost: View {
    @EnvironmentObject var store: Store
    var body: some View {
        if let s = store.sheet {
            ZStack {
                Color.black.opacity(0.28).contentShape(Rectangle()).onTapGesture { store.sheet = nil }
                view(s).padding(20).frame(width: { if case .tidy = s { 560 } else { 420 } }())
                    .background(Color(nsColor: .windowBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.primary.opacity(0.12)))
                    .shadow(color: .black.opacity(0.3), radius: 24, y: 8)
            }
        }
    }
    @ViewBuilder private func view(_ s: Sheet) -> some View {
        switch s {
        case let .newBranch(from, label): NewBranchSheet(from: from, label: label)
        case let .rename(b): NameSheet(title: "Rename \(b.name)", field: "New name", button: "Rename", initial: b.name) { n in
            store.perform("Renaming") { try await $0.renameBranch(b.name, to: n) } }
        case let .tag(c): NameSheet(title: "Create tag", field: "Tag name", button: "Create tag", note: "Tags \(c.short), and goes to the remote with your next push.") { n in
            store.perform("Tagging") { try await $0.tag(n, at: c.sha) } }
        case let .tidy(c, squash): TidySheet(commits: c, squash: squash)
        case let .deleteBranch(b): DeleteBranchSheet(branch: b)
        case let .switching(b): SwitchSheet(branch: b)
        case let .merge(m): MergeSheet(mode: m)
        case .clone: CloneSheet()
        case let .create(p): CreateSheet(path: p)
        case .publishRepo: PublishSheet()
        case .repoSettings: SettingsSheet()
        case .appSettings: AppSettingsSheet()
        case let .confirm(c):
            SheetBody(title: c.title, message: c.message) {} actions: {
                Button(c.button, role: c.destructive ? .destructive : nil) { store.sheet = nil; c.action() }
                    .buttonStyle(.borderedProminent).tint(c.destructive ? .red : .accentColor).keyboardShortcut(.defaultAction)
            }
        }
    }
}

struct SheetBody<C: View, A: View>: View {
    @EnvironmentObject var store: Store
    let title: String
    var message: String? = nil
    @ViewBuilder let content: C
    @ViewBuilder let actions: A
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.title3.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
            if let message { Text(message).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            content
            HStack { Spacer(); Button("Cancel") { store.sheet = nil }; actions }.controlSize(.large).padding(.top, 4)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Field: View {
    let label: String
    @Binding var text: String
    var prompt = "", focus = false
    @FocusState private var focused: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.callout)
            TextField("", text: $text, prompt: Text(prompt)).textFieldStyle(.roundedBorder).focused($focused).accessibilityLabel(label)
        }.onAppear { if focus { DispatchQueue.main.async { focused = true } } }
    }
}

struct NameSheet: View {
    let title: String, field: String, button: String
    var initial = "", note: String? = nil
    let action: (String) -> Void
    @LocalState private var name = ""
    private var clean: String { name.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: " ", with: "-") }
    var body: some View {
        SheetBody(title: title, message: note) { Field(label: field, text: $name, focus: true) } actions: {
            Button(button) { action(clean) }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction).disabled(clean.isEmpty || clean == initial)
        }.onAppear { name = initial }
    }
}

struct NewBranchSheet: View {
    @EnvironmentObject var store: Store
    let from: String?, label: String
    @LocalState private var name = ""
    @LocalState private var useDefault = false
    private var clean: String { name.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: " ", with: "-") }
    var body: some View {
        SheetBody(title: "New branch") {
            Field(label: "Name", text: $name, focus: true)
            if from == nil, let d = store.defaultBranch, d != store.status.branch {
                Picker("Based on", selection: $useDefault) { Text(label).tag(false); Text(d).tag(true) }.pickerStyle(.radioGroup)
            } else { Text("Based on \(label)").font(.callout).foregroundStyle(.secondary) }
            if !store.status.files.isEmpty { Text("Your uncommitted changes come with you.").font(.callout).foregroundStyle(.secondary) }
        } actions: {
            Button("Create branch") {
                let d = store.defaultBranch
                let base = useDefault ? (store.branches.first { !$0.isRemote && $0.name == d } ?? store.branches.first { $0.shortName == d })?.name : from
                store.createBranch(clean, from: base)
            }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction).disabled(clean.isEmpty)
        }
    }
}

struct SwitchSheet: View {
    @EnvironmentObject var store: Store
    let branch: Branch
    @LocalState private var stash = true
    var body: some View {
        SheetBody(title: "Switch to \(branch.shortName)", message: "You have uncommitted changes. What should happen to them?") {
            Picker("", selection: $stash) {
                Text("Stash them on \(store.branchLabel)").tag(true)
                Text("Bring them to \(branch.shortName)").tag(false)
            }.pickerStyle(.radioGroup).labelsHidden()
        } actions: {
            Button("Switch branch") { store.checkout(branch, stashFirst: stash) }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
        }
    }
}

struct DeleteBranchSheet: View {
    @EnvironmentObject var store: Store
    let branch: Branch
    @LocalState private var remote = false
    @LocalState private var merged = true
    var body: some View {
        SheetBody(title: "Delete \(branch.name)?", message: branch.isRemote ? "This deletes the branch on \(branch.remote ?? "the remote") for everyone." : nil) {
            if !merged { Label("It has commits that aren't in \(store.branchLabel).", systemImage: "exclamationmark.triangle").foregroundStyle(.orange) }
            if let u = branch.upstream, !branch.isRemote, store.branches.contains(where: { $0.isRemote && $0.name == u }) { Toggle("Also delete \(u)", isOn: $remote) }
        } actions: {
            Button("Delete", role: .destructive) {
                let r = remote
                store.perform("Deleting \(branch.name)") { try await $0.deleteBranch(branch, alsoRemote: r) }
            }.buttonStyle(.borderedProminent).tint(.red)
        }.task { merged = await store.git.isMerged(branch.name) }
    }
}

struct MergeSheet: View {
    @EnvironmentObject var store: Store
    @LocalState var mode: MergeMode
    @LocalState private var query = ""
    @LocalState private var picked: Branch?
    @LocalState private var preview: MergePreview?
    private var list: [Branch] {
        store.branches.filter { !$0.isHead && (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)) }
            .sorted { ($0.name == store.defaultBranch ? 0 : 1) < ($1.name == store.defaultBranch ? 0 : 1) }
    }
    var body: some View {
        SheetBody(title: mode == .rebase ? "Rebase \(store.branchLabel) onto…" : "Merge into \(store.branchLabel)") {
            Picker("", selection: $mode) {
                Text("Merge").tag(MergeMode.merge); Text("Squash").tag(MergeMode.squash); Text("Rebase").tag(MergeMode.rebase)
            }.pickerStyle(.segmented).labelsHidden()
            SearchField(prompt: "Find a branch", text: $query, autofocus: true)
            ScrollView {
                LazyVStack(spacing: 1) {
                    ForEach(list) { b in
                        Row(selected: picked == b, action: { picked = b }) {
                            HStack { Text(b.name).lineLimit(1).truncationMode(.middle); Spacer(); Text(b.date.formatted(.relative(presentation: .named))).font(.caption).foregroundStyle(.secondary) }
                        }
                    }
                }
            }.frame(height: 190)
            status.font(.callout).frame(minHeight: 34, alignment: .topLeading)
        } actions: {
            Button(mode.rawValue) { if let p = picked { store.integrate(p, mode) } }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                .disabled(picked == nil || (preview?.commits == 0))
        }
        .task(id: picked) {
            preview = nil
            guard let p = picked else { return }
            let r = try? await store.git.previewMerge(p.name)
            if !Task.isCancelled { preview = r }
        }
    }
    @ViewBuilder private var status: some View {
        if let p = picked {
            if let v = preview {
                if v.commits == 0 { Text("\(store.branchLabel) already has everything from \(p.name).").foregroundStyle(.secondary) }
                else if mode == .rebase { Text("Your commits are replayed on top of \(v.commits) new \(v.commits == 1 ? "commit" : "commits"). Pushed branches need a force push afterwards.").foregroundStyle(.secondary) }
                else if v.conflicts.isEmpty { Label("\(v.commits) \(v.commits == 1 ? "commit merges" : "commits merge") cleanly.", systemImage: "checkmark.circle").foregroundStyle(.green) }
                else { Label("Conflicts in \(v.conflicts.count) \(v.conflicts.count == 1 ? "file" : "files"), which you'll resolve next.", systemImage: "exclamationmark.triangle").foregroundStyle(.orange).help(v.conflicts.joined(separator: "\n")) }
            } else { Text("Checking…").foregroundStyle(.secondary) }
        } else { Text("Choose a branch.").foregroundStyle(.secondary) }
    }
}

struct CloneSheet: View {
    @EnvironmentObject var store: Store
    @LocalState private var url = ""
    @LocalState private var folder = UserDefaults.standard.string(forKey: "cloneFolder") ?? NSHomeDirectory()
    @LocalState private var hosted: [HostedRepo] = []
    @LocalState private var note: String?

    private var source: String {
        let u = url.trimmingCharacters(in: .whitespacesAndNewlines)
        // owner/name is shorthand for GitHub
        return u.split(separator: "/").count == 2 && !u.contains(":") && !u.hasPrefix("/") && !u.hasPrefix("~") && !u.hasPrefix(".") ? "https://github.com/\(u).git" : u
    }
    private var name: String {
        var n = source.split(whereSeparator: { $0 == "/" || $0 == ":" }).last.map(String.init) ?? ""
        if n.hasSuffix(".git") { n.removeLast(4) }
        return n
    }
    private var matches: [HostedRepo] { url.isEmpty ? hosted : hosted.filter { $0.nameWithOwner.localizedCaseInsensitiveContains(url) } }

    var body: some View {
        SheetBody(title: "Clone a repository") {
            Field(label: "URL or owner/name", text: $url, prompt: "https://github.com/owner/name", focus: true)
            if !matches.isEmpty {
                ScrollView {
                    LazyVStack(spacing: 1) {
                        ForEach(matches) { r in
                            Row(selected: url == r.nameWithOwner, action: { url = r.nameWithOwner }) {
                                HStack { Text(r.nameWithOwner).lineLimit(1); Spacer(); if r.isPrivate { Image(systemName: "lock").font(.caption).foregroundStyle(.secondary).accessibilityLabel("Private") } }
                            }
                        }
                    }
                }.frame(height: 150)
            } else if let note { Text(note).font(.caption).foregroundStyle(.secondary) }
            HStack {
                Text((folder as NSString).abbreviatingWithTildeInPath + "/" + name).lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
                Spacer()
                Button("Choose folder…") { if let u = store.pick("Choose", message: "Where should the clone go?")?.first { folder = u.path; UserDefaults.standard.set(folder, forKey: "cloneFolder") } }
            }.font(.callout)
        } actions: {
            Button("Clone") {
                let s = source, dest = folder + "/" + name, n = name
                let p: Git.Progress = { l in Task { @MainActor in store.progress = l } }
                store.perform("Cloning \(n)") { _ in try await Git.clone(s, to: dest, onProgress: p); store.register([dest]) }
            }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction).disabled(name.isEmpty)
        }
        .task { do { hosted = try await Git.hostedRepos() } catch { note = "Sign in with “gh auth login” to list your GitHub repositories here." } }
    }
}

struct CreateSheet: View {
    @EnvironmentObject var store: Store
    let path: String
    var body: some View {
        SheetBody(title: "Create a repository here?", message: "\((path as NSString).abbreviatingWithTildeInPath) isn't a git repository yet. Your files stay as they are.") {} actions: {
            Button("Create repository") {
                store.perform("Creating repository") { _ in
                    if await Git.topLevel(of: path) == nil { try await Git.initialize(at: path) }
                    store.register([await Git.topLevel(of: path) ?? path])
                }
            }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
        }
    }
}

struct PublishSheet: View {
    @EnvironmentObject var store: Store
    @LocalState private var name = ""
    @LocalState private var isPrivate = true
    var body: some View {
        SheetBody(title: "Publish to GitHub") {
            Field(label: "Name", text: $name, focus: true)
            Toggle("Keep this code private", isOn: $isPrivate)
        } actions: {
            Button("Publish") {
                let n = name.trimmingCharacters(in: .whitespaces), p = isPrivate
                store.perform("Publishing") { try await $0.publish(name: n, isPrivate: p); store.say("Published \(n)") }
            }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
        }.onAppear { name = (store.repo?.name ?? "").replacingOccurrences(of: " ", with: "-") }
    }
}

struct SettingsSheet: View {
    @EnvironmentObject var store: Store
    @LocalState private var url = ""
    @LocalState private var user = ""
    @LocalState private var email = ""
    @LocalState private var original = ("", "", "")
    @LocalState private var ready = false
    var body: some View {
        let remote = store.remote ?? "origin"
        SheetBody(title: "Repository settings") {
            Field(label: "Remote (\(remote))", text: $url, prompt: "https://github.com/owner/name.git")
            Field(label: "Author name", text: $user)
            Field(label: "Author email", text: $email)
            Text("The author applies to this repository only.").font(.caption).foregroundStyle(.secondary)
        } actions: {
            Button("Save") {
                let new = (url.trimmingCharacters(in: .whitespaces), user, email), old = original
                store.perform("Saving") { g in
                    if new.0 != old.0 { try await g.setRemote(remote, url: new.0) }
                    if new.1 != old.1 { try await g.setConfig("user.name", new.1) }
                    if new.2 != old.2 { try await g.setConfig("user.email", new.2) }
                }
            }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction).disabled(!ready)
        }
        .task {
            let g = store.git
            url = await g.remoteURL(remote) ?? ""; user = await g.config("user.name") ?? ""; email = await g.config("user.email") ?? ""
            original = (url, user, email); ready = true
        }
    }
}
