import SwiftUI
import GitCore

struct RootView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        VStack(spacing: 0) {
            Toolbar()
            Divider()
            if let e = store.error { ErrorBanner(text: e) }
            content
        }
        .overlay(alignment: .topLeading) { foldouts }
        .overlay(alignment: .bottom) { toast }
        .overlay { SheetHost() }
        .background { Shortcuts() }
        .dropDestination(for: URL.self) { urls, _ in store.add(urls); return true }
        .animation(.easeOut(duration: 0.12), value: store.notice)
    }

    @ViewBuilder private var content: some View {
        if store.repo == nil { Welcome() }
        else if store.overview { OverviewView() }
        else if let e = store.loadError { missing(e) }
        else if store.loaded {
            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    TabBar()
                    if store.tab == .changes { ChangesView() } else { HistoryList() }
                }
                .frame(width: 270)
                Divider()
                Group { if store.tab == .changes { ChangesDetail() } else { CommitDetail() } }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(nsColor: .textBackgroundColor).opacity(0.6))
            }
        } else { ProgressView().controlSize(.small).frame(maxWidth: .infinity, maxHeight: .infinity) }
    }

    private func missing(_ e: String) -> some View {
        VStack(spacing: 14) {
            Empty(icon: "folder.badge.questionmark", title: "Can't open \(store.repo?.name ?? "")", text: e).fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Try again") { store.refresh() }
                Button("Remove from list") { if let r = store.repo { store.remove(r) } }
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder private var foldouts: some View {
        if let f = store.foldout {
            ZStack(alignment: .topLeading) {
                Color.black.opacity(0.18).contentShape(Rectangle()).onTapGesture { store.foldout = nil }
                Group { if f == .repos { RepoFoldout() } else { BranchFoldout() } }
                    .frame(width: 330).frame(maxHeight: .infinity)
                    .background(.regularMaterial)
                    .background(Color(nsColor: .windowBackgroundColor))
                    .overlay(alignment: .trailing) { Color.primary.opacity(0.15).frame(width: 1) }
                    .overlay(alignment: .leading) { if f == .branches { Color.primary.opacity(0.15).frame(width: 1) } }
                    .padding(.leading, f == .repos ? 0 : Toolbar.repoWidth)
            }
            .padding(.top, Toolbar.height + 1)
        }
    }

    @ViewBuilder private var toast: some View {
        if let n = store.notice {
            Text(n).font(.callout).padding(.horizontal, 14).padding(.vertical, 8)
                .background(.regularMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(.primary.opacity(0.1)))
                .shadow(color: .black.opacity(0.15), radius: 8, y: 2)
                .padding(.bottom, 16).transition(.opacity)
        }
    }
}

struct Toolbar: View {
    static let height: CGFloat = 50
    static let repoWidth: CGFloat = 270
    @EnvironmentObject var store: Store

    var body: some View {
        HStack(spacing: 0) {
            Segment(icon: store.overview ? "square.stack" : "folder", caption: store.overview ? "Showing" : "Current repository", title: store.overview ? "All repositories" : store.repo?.name ?? "None", open: store.foldout == .repos) {
                store.foldout = store.foldout == .repos ? nil : .repos
            }.frame(width: Self.repoWidth)
            Divider()
            if store.repo != nil, store.loadError == nil, !store.overview {
                Segment(icon: "arrow.triangle.branch", caption: store.operation == .rebase ? "Rebasing" : "Current branch", title: store.branchLabel, open: store.foldout == .branches) {
                    store.foldout = store.foldout == .branches ? nil : .branches
                }.frame(minWidth: 140, maxWidth: 240)
                Divider()
                SyncButton().frame(minWidth: 150, maxWidth: 250)
                Divider()
            }
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                if let v = store.update {
                    Button("Update") { store.open(Updates.page) }.buttonStyle(.bordered).controlSize(.small).help("GitBar \(v) is available")
                }
                Button { store.pinned.toggle() } label: { Image(systemName: store.pinned ? "pin.fill" : "pin") }
                    .help(store.pinned ? "Close when you click elsewhere" : "Keep open when you click elsewhere")
                    .accessibilityLabel(store.pinned ? "Unpin window" : "Pin window")
                MoreMenu()
            }
            .buttonStyle(IconButton()).padding(.horizontal, 10)
        }
        .frame(height: Self.height)
    }
}

struct Segment: View {
    let icon: String, caption: String, title: String, open: Bool
    let action: () -> Void
    @LocalState private var hover = false
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon).foregroundStyle(.secondary).frame(width: 16)
                VStack(alignment: .leading, spacing: 1) {
                    Text(caption).font(.caption).foregroundStyle(.secondary)
                    Text(title).fontWeight(.semibold).lineLimit(1).truncationMode(.middle)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.down").font(.caption2.weight(.semibold)).foregroundStyle(.secondary).rotationEffect(.degrees(open ? 180 : 0))
            }
            .padding(.horizontal, 14).frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.primary.opacity(open ? 0.08 : (hover ? 0.05 : 0)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).onHover { hover = $0 }
        .accessibilityLabel("\(caption): \(title)")
    }
}

struct SyncButton: View {
    @EnvironmentObject var store: Store
    @LocalState private var hover = false

    private var info: (String, String) {
        let r = store.remote ?? ""
        switch store.sync {
        case .publishRepo: return ("square.and.arrow.up", "Publish repository")
        case .publishBranch: return ("arrow.up.to.line", "Publish branch")
        case .pull: return ("arrow.down", "Pull \(r)")
        case .push: return ("arrow.up", "Push \(r)")
        case .fetch: return ("arrow.triangle.2.circlepath", "Fetch \(r)")
        }
    }
    private var caption: String {
        if store.busy != nil { return store.progress.isEmpty ? "Working…" : store.progress }
        if store.fetching { return "Checking for updates…" }
        switch store.sync {
        case .publishRepo: return "Put this on GitHub"
        case .publishBranch: return "Only on this Mac"
        default:
            guard let d = store.lastFetch else { return "Never fetched" }
            return "Fetched " + (Date().timeIntervalSince(d) < 60 ? "just now" : d.formatted(.relative(presentation: .named)))
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            Button { store.runSync() } label: {
                HStack(spacing: 10) {
                    if store.busy != nil { ProgressView().controlSize(.small).frame(width: 16) }
                    else { Image(systemName: info.0).foregroundStyle(.secondary).frame(width: 16) }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(store.busy ?? info.1).fontWeight(.semibold).lineLimit(1)
                        Text(caption).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    AheadBehind(ahead: store.status.ahead, behind: store.status.behind)
                }
                .padding(.leading, 14).frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
            }
            .buttonStyle(.plain).disabled(store.busy != nil || store.operation != nil)
            Menu {
                Button("Fetch") { store.fetch() }
                Button("Pull") { store.pull() }
                Button("Pull with rebase") { store.pull(rebase: true) }
                Button("Push") { store.push() }
                Divider()
                Button("Force push…", role: .destructive) { store.push(force: true) }
            } label: { Image(systemName: "chevron.down").font(.caption2.weight(.semibold)) }
                .menuStyle(.button).buttonStyle(IconButton()).menuIndicator(.hidden).fixedSize()
                .disabled(store.remote == nil || store.busy != nil || store.operation != nil)
                .padding(.horizontal, 6).accessibilityLabel("More sync actions")
        }
        .background(Color.primary.opacity(hover ? 0.05 : 0)).onHover { hover = $0 }
    }
}

struct AheadBehind: View {
    let ahead: Int, behind: Int
    var body: some View {
        HStack(spacing: 5) {
            if ahead > 0 { Text("↑\(ahead)").accessibilityLabel("\(ahead) to push") }
            if behind > 0 { Text("↓\(behind)").accessibilityLabel("\(behind) to pull") }
        }
        .font(.caption.weight(.medium).monospacedDigit()).foregroundStyle(.secondary)
    }
}

struct MoreMenu: View {
    @EnvironmentObject var store: Store
    var body: some View {
        Menu {
            if store.repo != nil, !store.overview {
                if let e = store.editor { Button("Open in \(e.name)") { store.openInEditor() } }
                Button("Open in Terminal") { store.openTerminal() }
                Button("Show in Finder") { store.reveal() }
                if store.webURL != nil { Button(store.isGitHub ? "View on GitHub" : "View in browser") { store.openWeb() } }
                Divider()
                Button("Merge into current branch…") { store.sheet = .merge(.merge) }
                Button("Squash and merge…") { store.sheet = .merge(.squash) }
                Button("Rebase current branch…") { store.sheet = .merge(.rebase) }
                if store.isGitHub { Button("Create pull request") { store.createPullRequest() }.disabled(store.status.branch == nil) }
                Divider()
                Button("Stash all changes") { store.stashAll() }.disabled(store.status.files.isEmpty)
                Button("Discard all changes…") { store.askDiscard(store.status.files) }.disabled(store.status.files.isEmpty)
                Divider()
                Button("Repository settings…") { store.sheet = .repoSettings }
                Divider()
            }
            Button("GitBar settings…") { store.sheet = .appSettings }
            Divider()
            Button("Quit GitBar") { NSApp.terminate(nil) }
        } label: { Image(systemName: "ellipsis") }
            .menuStyle(.button).menuIndicator(.hidden).fixedSize().accessibilityLabel("More")
    }
}

struct TabBar: View {
    @EnvironmentObject var store: Store
    var body: some View {
        HStack(spacing: 0) {
            tab("Changes", .changes, count: store.status.files.count)
            tab("History", .history, count: 0)
        }
        .frame(height: 34).overlay(alignment: .bottom) { Divider() }
    }
    private func tab(_ t: String, _ v: Tab, count: Int) -> some View {
        let on = store.tab == v
        return Button { store.tab = v } label: {
            HStack(spacing: 6) {
                Text(t).fontWeight(on ? .semibold : .regular)
                if count > 0 {
                    Text("\(count)").font(.caption.monospacedDigit()).padding(.horizontal, 6).padding(.vertical, 1)
                        .background(.primary.opacity(0.1), in: Capsule())
                }
            }
            .foregroundStyle(on ? .primary : .secondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
            .overlay(alignment: .bottom) { if on { Rectangle().fill(Color.accentColor).frame(height: 2) } }
        }.buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
    }
}

struct Shortcuts: View {
    @EnvironmentObject var store: Store
    var body: some View {
        ZStack {
            Button("") { store.foldout = .repos }.keyboardShortcut("t")
            Button("") { store.openOverview() }.keyboardShortcut("0").disabled(store.repo == nil)
            Button("") { store.chooseFolder() }.keyboardShortcut("o")
            Button("") { store.refresh(); store.loadBadges() }.keyboardShortcut("r")
            Button("") { store.sheet = .appSettings }.keyboardShortcut(",")
            // These act on the current repository, so not while it's out of sight.
            if store.repo != nil, !store.overview {
                Button("") { store.tab = .changes }.keyboardShortcut("1")
                Button("") { store.tab = .history }.keyboardShortcut("2")
                Button("") { store.foldout = .branches }.keyboardShortcut("b")
                Button("") { store.sheet = .newBranch(from: nil, label: store.branchLabel) }.keyboardShortcut("n", modifiers: [.command, .shift])
                Button("") { store.push() }.keyboardShortcut("p")
                Button("") { store.pull() }.keyboardShortcut("p", modifiers: [.command, .shift])
                Button("") { store.openInEditor() }.keyboardShortcut("e")
            }
        }
        .opacity(0).accessibilityHidden(true).allowsHitTesting(false).disabled(store.sheet != nil)
    }
}

// MARK: Shared pieces

struct IconButton: ButtonStyle {
    @LocalState private var hover = false
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration c: Configuration) -> some View {
        c.label.frame(width: 26, height: 26)
            .background(Color.primary.opacity(c.isPressed ? 0.14 : (hover && enabled ? 0.08 : 0)), in: RoundedRectangle(cornerRadius: 6))
            .contentShape(Rectangle()).opacity(enabled ? 1 : 0.4).onHover { hover = $0 }
    }
}

struct Empty: View {
    let icon: String, title: String, text: String
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 28, weight: .light)).foregroundStyle(.secondary)
            Text(title).font(.headline)
            if !text.isEmpty { Text(text).font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center).frame(maxWidth: 340) }
        }.padding(24).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ErrorBanner: View {
    @EnvironmentObject var store: Store
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            ScrollView { Text(text).font(.callout).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading) }
                .frame(maxHeight: 90).fixedSize(horizontal: false, vertical: true)
            Button { store.copy(text) } label: { Image(systemName: "doc.on.doc") }.buttonStyle(IconButton()).help("Copy").accessibilityLabel("Copy error")
            Button { store.error = nil } label: { Image(systemName: "xmark") }.buttonStyle(IconButton()).help("Dismiss").accessibilityLabel("Dismiss error")
        }
        .padding(.horizontal, 14).padding(.vertical, 8).background(Color.orange.opacity(0.12)).overlay(alignment: .bottom) { Divider() }
    }
}

struct SearchField: View {
    let prompt: String
    @Binding var text: String
    var autofocus = false
    @FocusState private var focused: Bool
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").font(.caption).foregroundStyle(.secondary)
            TextField(prompt, text: $text).textFieldStyle(.plain).focused($focused)
            if !text.isEmpty {
                Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }.buttonStyle(.plain).accessibilityLabel("Clear")
            }
        }
        .padding(.horizontal, 8).frame(height: 26)
        .background(.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))
        .onAppear { if autofocus { DispatchQueue.main.async { focused = true } } }
    }
}

struct Row<Content: View>: View {
    var selected = false
    let action: () -> Void
    @ViewBuilder let content: Content
    @LocalState private var hover = false
    var body: some View {
        Button(action: action) {
            content.padding(.horizontal, 10).padding(.vertical, 6).frame(maxWidth: .infinity, alignment: .leading)
                .background(selected ? Color.accentColor.opacity(0.2) : Color.primary.opacity(hover ? 0.06 : 0), in: RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
        }.buttonStyle(.plain).onHover { hover = $0 }
    }
}

struct SectionTitle: View {
    let text: String
    init(_ t: String) { text = t }
    var body: some View {
        Text(text).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 10).padding(.top, 10).padding(.bottom, 2)
    }
}

struct Welcome: View {
    @EnvironmentObject var store: Store
    var body: some View {
        VStack(spacing: 16) {
            Empty(icon: "folder.badge.plus", title: "Add your first repository", text: "Pick a repository, or a folder full of them. You can also drop a folder here.").fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Add folder…") { store.chooseFolder() }.buttonStyle(.borderedProminent)
                Button("Clone…") { store.sheet = .clone }
            }.controlSize(.large)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: Foldouts

struct RepoFoldout: View {
    @EnvironmentObject var store: Store
    @LocalState private var query = ""
    private var shown: [Repo] { query.isEmpty ? store.repos : store.repos.filter { $0.path.localizedCaseInsensitiveContains(query) } }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                SearchField(prompt: "Find a repository", text: $query, autofocus: true).onSubmit { if let f = shown.first { store.select(f) } }
                Menu {
                    Button("Add folder…") { store.chooseFolder() }
                    Button("Clone repository…") { store.sheet = .clone }
                    Button("Create new repository…") {
                        if let u = store.pick("Create here", message: "Choose or create the folder for the new repository.")?.first { store.sheet = .create(u.path) }
                    }
                } label: { Label("Add", systemImage: "plus") }.fixedSize()
            }.padding(10)
            Divider()
            if shown.isEmpty { Empty(icon: "folder", title: query.isEmpty ? "No repositories yet" : "No matches", text: "") }
            ScrollView {
                LazyVStack(spacing: 1) {
                    if query.isEmpty, store.repos.count > 1 {
                        Row(selected: store.overview, action: { store.openOverview() }) {
                            HStack { Label("All repositories", systemImage: "square.stack"); Spacer(); if !store.waiting.isEmpty { Text("\(store.waiting.count) waiting").font(.caption).foregroundStyle(.secondary) } }
                        }.padding(.bottom, 4)
                    }
                    ForEach(shown) { row($0) }
                }.padding(8)
            }
        }
        .onAppear { store.loadBadges() }
    }

    private func row(_ r: Repo) -> some View {
        let b = store.badges[r.path] ?? RepoBadge()
        return Row(selected: r == store.repo && !store.overview, action: { store.select(r) }) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(r.name).lineLimit(1)
                    Text(r.exists ? r.folder : "Folder not found").font(.caption).foregroundStyle(r.exists ? AnyShapeStyle(.secondary) : AnyShapeStyle(.orange)).lineLimit(1).truncationMode(.middle)
                }
                Spacer(minLength: 4)
                AheadBehind(ahead: b.ahead, behind: b.behind)
                if b.changes > 0 { Circle().fill(Color.accentColor).frame(width: 7, height: 7).help("\(b.changes) changed files").accessibilityLabel("\(b.changes) changed files") }
            }
        }
        .contextMenu {
            Button("Show in Finder") { store.reveal(in: r) }
            Button("Copy path") { store.copy(r.path) }
            Divider()
            Button("Remove from list") { store.remove(r) }
        }
    }
}

struct ChecksIcon: View {
    let checks: Checks
    var body: some View {
        let (icon, color): (String, Color) = switch checks.state {
        case .passed: ("checkmark.circle.fill", .green)
        case .failed: ("xmark.circle.fill", .red)
        default: ("clock", .orange)
        }
        if checks.state != .none { Image(systemName: icon).foregroundStyle(color).help(checks.summary).accessibilityLabel("Checks: \(checks.summary)") }
    }
}

struct BranchFoldout: View {
    @EnvironmentObject var store: Store
    @LocalState private var query = ""

    private func match(_ b: Branch) -> Bool { query.isEmpty || b.name.localizedCaseInsensitiveContains(query) }
    private var locals: [Branch] { store.branches.filter { !$0.isRemote && match($0) } }
    private var remotes: [Branch] {
        let have = Set(store.branches.filter { !$0.isRemote }.map(\.name))
        return store.branches.filter { $0.isRemote && !have.contains($0.shortName) && match($0) }
    }
    private var recent: [Branch] {
        store.recent.compactMap { n in locals.first { $0.name == n && $0.name != store.defaultBranch && !$0.isHead } }.prefix(4).map { $0 }
    }

    var body: some View {
        VStack(spacing: 0) {
            if store.isGitHub {
                Picker("", selection: $store.showsPullRequests) { Text("Branches").tag(false); Text("Pull requests").tag(true) }
                    .pickerStyle(.segmented).labelsHidden().padding([.horizontal, .top], 10)
            }
            if store.showsPullRequests && store.isGitHub { pulls } else { list }
        }
    }

    private var list: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                SearchField(prompt: "Find a branch", text: $query, autofocus: true).onSubmit {
                    if let b = locals.first ?? remotes.first { store.switchTo(b) }
                }
                Button("New") { store.sheet = .newBranch(from: nil, label: store.branchLabel) }
            }.padding(10)
            Divider()
            ScrollView {
                LazyVStack(spacing: 1) {
                    let def = locals.filter { $0.name == store.defaultBranch }
                    let rec = recent
                    let rest = locals.filter { b in !def.contains(b) && !rec.contains(b) }
                    section("Default branch", def); section("Recent", rec)
                    section(def.isEmpty && rec.isEmpty ? "Branches" : "Other branches", rest); section("On the remote", remotes)
                }.padding(.horizontal, 8).padding(.bottom, 8)
                if locals.isEmpty && remotes.isEmpty {
                    VStack(spacing: 10) {
                        Text(query.isEmpty ? "No branches yet" : "No branch called “\(query)”").foregroundStyle(.secondary)
                        if !query.isEmpty { Button("Create it") { store.createBranch(query.replacingOccurrences(of: " ", with: "-"), from: nil) } }
                    }.padding(30)
                }
            }
            Divider()
            Button { store.sheet = .merge(.merge) } label: {
                Label("Merge into \(store.branchLabel)…", systemImage: "arrow.triangle.merge").lineLimit(1).frame(maxWidth: .infinity)
            }.controlSize(.large).padding(10).disabled(store.operation != nil || store.status.oid == nil)
        }
    }

    @ViewBuilder private func section(_ title: String, _ items: [Branch]) -> some View {
        if !items.isEmpty {
            SectionTitle(title)
            ForEach(items) { b in
                Row(selected: b.isHead, action: { store.switchTo(b) }) {
                    HStack(spacing: 8) {
                        Image(systemName: b.isHead ? "checkmark" : "arrow.triangle.branch").font(.caption).foregroundStyle(.secondary).frame(width: 14)
                        Text(b.name).lineLimit(1).truncationMode(.middle).help(b.name)
                        Spacer(minLength: 4)
                        Text(b.date.formatted(.relative(presentation: .named, unitsStyle: .abbreviated))).font(.caption).foregroundStyle(.secondary).fixedSize()
                    }
                }.contextMenu { menu(b) }
            }
        }
    }

    @ViewBuilder private func menu(_ b: Branch) -> some View {
        Button("New branch from here…") { store.sheet = .newBranch(from: b.name, label: b.name) }
        Button("View history") { store.foldout = nil; store.tab = .history; store.showHistory(of: b.isHead ? nil : b.ref) }
        if !b.isHead {
            Button("Merge into current branch") { store.integrate(b, .merge) }
            Button("Rebase current branch onto this") { store.integrate(b, .rebase) }
        }
        Divider()
        Button("Copy name") { store.copy(b.name) }
        if store.isGitHub && (b.isRemote || b.upstream != nil) { Button("View on GitHub") { store.openWeb("/tree/" + (b.shortName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? "")) } }
        Divider()
        if !b.isRemote { Button("Rename…") { store.sheet = .rename(b) } }
        Button("Delete…", role: .destructive) { store.sheet = .deleteBranch(b) }.disabled(b.isHead)
    }

    @ViewBuilder private var pulls: some View {
        Group {
            if let e = store.pullRequestError { Empty(icon: "exclamationmark.triangle", title: "Couldn't load pull requests", text: e) }
            else if let prs = store.pullRequests {
                if prs.isEmpty { Empty(icon: "arrow.triangle.pull", title: "No open pull requests", text: "") }
                else {
                    ScrollView {
                        LazyVStack(spacing: 1) {
                            ForEach(prs) { p in
                                Row(action: { store.perform("Checking out #\(p.number)") { try await $0.checkoutPR(p.number) } }) {
                                    HStack(spacing: 10) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(p.title).lineLimit(2)
                                            Text("#\(p.number) by \(p.author.login)\(p.isDraft ? " · Draft" : "")").font(.caption).foregroundStyle(.secondary)
                                        }
                                        Spacer(minLength: 4)
                                        ChecksIcon(checks: p.checks)
                                    }
                                }.contextMenu {
                                    if let u = URL(string: p.url) { Button("View on GitHub") { store.open(u) } }
                                    if p.checks.state != .none, let u = URL(string: p.url + "/checks") { Button("View checks") { store.open(u) } }
                                }
                            }
                        }.padding(8)
                    }
                }
            } else { ProgressView().controlSize(.small).frame(maxWidth: .infinity, maxHeight: .infinity) }
        }
        .onAppear { store.loadPullRequests() }
        Divider()
        Button("Create pull request") { store.createPullRequest() }.controlSize(.large).padding(10).disabled(store.status.branch == nil)
    }
}
