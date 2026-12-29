import SwiftUI
import GitCore

struct KindIcon: View {
    let kind: ChangeKind
    var body: some View {
        let (name, color): (String, Color) = switch kind {
        case .added: ("plus.square", .green)
        case .modified: ("dot.square", .orange)
        case .deleted: ("minus.square", .red)
        case .renamed: ("arrow.right.square", .blue)
        case .conflicted: ("exclamationmark.triangle", .orange)
        }
        Image(systemName: name).foregroundStyle(color).help(kind.rawValue.capitalized).accessibilityLabel(kind.rawValue)
    }
}

struct PathLabel: View {
    let file: FileChange
    var body: some View {
        HStack(spacing: 0) {
            if !file.dir.isEmpty { Text(file.dir + "/").foregroundStyle(.secondary).lineLimit(1).truncationMode(.head) }
            Text(file.name).lineLimit(1).truncationMode(.middle).layoutPriority(1)
        }.help(file.oldPath.map { "\($0) → \(file.path)" } ?? file.path)
    }
}

struct CheckBox: View {
    let state: Store.Check
    let label: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: state == .on ? "checkmark.square.fill" : (state == .mixed ? "minus.square.fill" : "square"))
                .font(.system(size: 14)).foregroundStyle(state == .off ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.accentColor))
                .frame(width: 18, height: 20).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel(label).accessibilityValue(state == .on ? "checked" : (state == .mixed ? "partly checked" : "unchecked"))
    }
}

struct ChangesView: View {
    @EnvironmentObject var store: Store
    @LocalState private var query = ""
    private var files: [FileChange] { query.isEmpty ? store.status.files : store.status.files.filter { $0.path.localizedCaseInsensitiveContains(query) } }

    var body: some View {
        VStack(spacing: 0) {
            if !store.status.files.isEmpty {
                HStack(spacing: 8) {
                    if store.operation == nil { CheckBox(state: store.allCheck, label: "Include all files") { store.toggleAll() } }
                    SearchField(prompt: "Filter files", text: $query)
                }.padding(.leading, store.operation == nil ? 8 : 12).padding(.trailing, 12).padding(.vertical, 8)
                Divider()
            }
            list
            if !store.stashes.isEmpty { Divider(); StashRow() }
            Divider()
            if store.operation != nil { OperationBox() } else { CommitBox() }
        }
    }

    private var list: some View {
        List(selection: $store.selection) {
            ForEach(files) { f in
                HStack(spacing: 6) {
                    if store.operation == nil { CheckBox(state: store.check(f), label: "Include \(f.path)") { store.toggle(f) } }
                    PathLabel(file: f)
                    Spacer(minLength: 4)
                    KindIcon(kind: f.kind)
                }
                .tag(f.path).listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain).scrollContentBackground(.hidden).environment(\.defaultMinListRowHeight, 26)
        .contextMenu(forSelectionType: String.self) { menu($0) } primaryAction: { if let p = $0.first { store.openInEditor(p) } }
        .overlay {
            if store.status.files.isEmpty { Text("No local changes").foregroundStyle(.secondary) }
            else if files.isEmpty { Text("No matching files").foregroundStyle(.secondary) }
        }
    }

    @ViewBuilder private func menu(_ paths: Set<String>) -> some View {
        let picked = store.status.files.filter { paths.contains($0.path) }
        if !picked.isEmpty {
            Button(picked.count == 1 ? "Discard changes…" : "Discard \(picked.count) files…", role: .destructive) { store.askDiscard(picked) }
            if picked.count == 1, let f = picked.first {
                Divider()
                Button("Ignore file") { store.ignore("/" + f.path) }
                if !f.dir.isEmpty { Button("Ignore folder \(f.dir)") { store.ignore("/" + f.dir + "/") } }
                let ext = (f.path as NSString).pathExtension
                if !ext.isEmpty { Button("Ignore all .\(ext) files") { store.ignore("*." + ext) } }
                Divider()
                if let e = store.editor, f.kind != .deleted { Button("Open in \(e.name)") { store.openInEditor(f.path) } }
                if f.kind != .deleted { Button("Show in Finder") { store.reveal(f.path) } }
                Button("Copy path") { store.copy(f.path) }
            }
        }
    }
}

struct StashRow: View {
    @EnvironmentObject var store: Store
    var body: some View {
        Menu {
            ForEach(store.stashes) { s in
                Menu("\(s.message) (\(s.date.formatted(.relative(presentation: .named))))") {
                    Button("Restore") { store.restore(s) }
                    Button("Discard…", role: .destructive) { store.askDrop(s) }
                }
            }
        } label: {
            HStack { Image(systemName: "tray.full"); Text("Stashed changes"); Spacer(); Text("\(store.stashes.count)").foregroundStyle(.secondary) }
                .contentShape(Rectangle())
        }
        .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).padding(.horizontal, 14).frame(height: 32)
    }
}

struct CommitBox: View {
    @EnvironmentObject var store: Store
    private var lastLocal: Commit? {
        guard store.historyRef == nil, let c = store.commits.first, c.sha == store.status.oid, store.unpushed.contains(c.sha) else { return nil }
        return c
    }

    var body: some View {
        VStack(spacing: 8) {
            if store.amending {
                HStack {
                    Text("Amending last commit").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("Cancel") { store.stopAmend() }.buttonStyle(.link).font(.caption)
                }
            }
            TextField("Summary", text: $store.summary).textFieldStyle(.plain).padding(.horizontal, 8).frame(height: 28).modifier(FieldBox())
                .overlay(alignment: .trailing) {
                    if store.summary.count > 72 { Text("\(store.summary.count)").font(.caption2.monospacedDigit()).foregroundStyle(.orange).padding(.trailing, 6).help("Summaries over 72 characters are often cut off") }
                }
            TextEditor(text: $store.details).font(.body).scrollContentBackground(.hidden).padding(.horizontal, 3).padding(.vertical, 6)
                .frame(height: 64).modifier(FieldBox())
                .overlay(alignment: .topLeading) {
                    if store.details.isEmpty { Text("Description").foregroundStyle(.tertiary).padding(.horizontal, 8).padding(.vertical, 6).allowsHitTesting(false) }
                }.accessibilityLabel("Description")
            Button { store.commitChanges() } label: { Text(label).lineLimit(1).truncationMode(.middle).frame(maxWidth: .infinity) }
                .buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.return, modifiers: .command).disabled(!store.canCommit)
                .help("⌘Return")
            if let c = lastLocal, !store.amending {
                HStack(spacing: 6) {
                    Text(c.subject).lineLimit(1).foregroundStyle(.secondary).help("Last commit: \(c.subject)")
                    Spacer(minLength: 4)
                    Button("Amend") { store.startAmend() }
                    Button("Undo") { store.undoCommit() }
                }.font(.caption).buttonStyle(.link).disabled(store.busy != nil)
            }
        }.padding(12)
    }
    private var label: String {
        if !store.conflicts.isEmpty { return "Resolve conflicts to commit" }
        if store.amending { return "Amend last commit" }
        let n = store.commitCount
        return n == 0 ? "Commit to \(store.branchLabel)" : "Commit \(n) \(n == 1 ? "file" : "files") to \(store.branchLabel)"
    }
}

struct FieldBox: ViewModifier {
    func body(content: Content) -> some View {
        content.background(Color(nsColor: .textBackgroundColor).opacity(0.7), in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.primary.opacity(0.13)))
    }
}

struct OperationBox: View {
    @EnvironmentObject var store: Store
    var body: some View {
        let n = store.conflicts.count, t = store.operation?.title ?? ""
        VStack(alignment: .leading, spacing: 8) {
            Text("\(t) in progress").fontWeight(.semibold)
            Text(n == 0 ? "All conflicts are resolved." : "\(n) \(n == 1 ? "file has" : "files have") conflicts. Fix them in your editor, or choose a side.")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("Abort") { store.askAbort() }
                Button("Continue") { store.continueOperation() }.buttonStyle(.borderedProminent)
            }.controlSize(.large).disabled(store.busy != nil)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(12)
    }
}

struct ChangesDetail: View {
    @EnvironmentObject var store: Store
    var body: some View {
        if store.status.files.isEmpty { AllClear() }
        else if store.selection.count > 1 { Empty(icon: "doc.on.doc", title: "\(store.selection.count) files selected", text: "Right-click to discard them, or use a checkbox to include or leave out all of them.") }
        else if let f = store.diffFile, let d = store.diff {
            VStack(spacing: 0) {
                DiffHeader(file: f, diff: d)
                if f.kind == .conflicted { ConflictBar(file: f) }
                DiffBody(file: f, diff: d, commit: nil).id(f.path)
            }
        } else { Color.clear }
    }
}

struct AllClear: View {
    @EnvironmentObject var store: Store
    private var next: (String, String)? {
        switch store.sync {
        case .publishRepo: ("This repository is only on this Mac.", "Publish repository")
        case .publishBranch: ("This branch hasn't been published yet.", "Publish branch")
        case .pull: ("\(store.status.behind) new on \(store.remote ?? "the remote").", "Pull")
        case .push: ("\(store.status.ahead) to push to \(store.remote ?? "the remote").", "Push")
        case .fetch: nil
        }
    }
    var body: some View {
        VStack(spacing: 14) {
            Empty(icon: "checkmark.circle", title: "No local changes", text: next?.0 ?? "Everything is committed and up to date.").fixedSize(horizontal: false, vertical: true)
            HStack {
                if let n = next { Button(n.1) { store.runSync() }.buttonStyle(.borderedProminent) }
                if let e = store.editor { Button("Open in \(e.name)") { store.openInEditor() } }
                Button("Show in Finder") { store.reveal() }
            }.disabled(store.busy != nil)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ConflictBar: View {
    @EnvironmentObject var store: Store
    let file: FileChange
    var body: some View {
        let rebase = store.operation == .rebase
        HStack(spacing: 8) {
            if let e = store.editor { Button("Open in \(e.name)") { store.openInEditor(file.path) } }
            Button(rebase ? "Use target branch" : "Use current") { resolve(.ours) }
            Button(rebase ? "Use my commit" : "Use incoming") { resolve(.theirs) }
            Spacer()
            Button("Mark resolved") {
                if store.git.hasMarkers(file.path) { store.error = "\(file.name) still has conflict markers." }
                else { store.perform("Resolving") { try await $0.markResolved([file.path]) } }
            }
        }.disabled(store.busy != nil).padding(.horizontal, 14).padding(.vertical, 8).background(Color.orange.opacity(0.1)).overlay(alignment: .bottom) { Divider() }
    }
    private func resolve(_ s: Side) { let f = file; store.perform("Resolving") { try await $0.resolve(f, using: s) } }
}
