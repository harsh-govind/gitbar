import SwiftUI
import GitCore

struct DiffHeader: View {
    @EnvironmentObject var store: Store
    let file: FileChange, diff: FileDiff
    var body: some View {
        HStack(spacing: 8) {
            KindIcon(kind: file.kind)
            if let o = file.oldPath { Text(o).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle); Image(systemName: "arrow.right").font(.caption).foregroundStyle(.secondary) }
            PathLabel(file: file).textSelection(.enabled)
            Spacer(minLength: 8)
            if !diff.lines.isEmpty {
                Text("+\(diff.added)").foregroundStyle(.green)
                Text("−\(diff.removed)").foregroundStyle(.red)
                Button { store.sideBySide.toggle() } label: { Image(systemName: store.sideBySide ? "rectangle" : "rectangle.split.2x1") }
                    .buttonStyle(IconButton()).help(store.sideBySide ? "Show in one column" : "Show side by side")
                    .accessibilityLabel(store.sideBySide ? "Show in one column" : "Show side by side")
            }
        }
        .font(.callout.monospacedDigit()).padding(.horizontal, 14).frame(height: 34).overlay(alignment: .bottom) { Divider() }
    }
}

struct DiffBody: View {
    @EnvironmentObject var store: Store
    let file: FileChange, diff: FileDiff, commit: Commit?
    @LocalState private var showLarge = false
    private static let images: Set<String> = ["png", "jpg", "jpeg", "gif", "webp", "bmp", "tiff", "heic", "ico", "icns"]

    var body: some View {
        if Self.images.contains((file.path as NSString).pathExtension.lowercased()) { ImageDiff(file: file, commit: commit) }
        else if diff.isBinary { Empty(icon: "doc.zipper", title: "Binary file", text: "There is no text to compare.") }
        else if file.path.hasSuffix("/") { Empty(icon: "folder", title: "Nested repository", text: "This folder is its own git repository.") }
        else if diff.lines.isEmpty { Empty(icon: "doc", title: "No text changes", text: file.kind == .renamed ? "The file was renamed." : "The file is empty, or only its permissions changed.") }
        else if diff.lines.count > 8000 && !showLarge {
            VStack(spacing: 12) {
                Empty(icon: "doc.text", title: "Large diff", text: "\(diff.lines.count) lines.").fixedSize(horizontal: false, vertical: true)
                Button("Show it") { showLarge = true }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            let pick = commit == nil && store.canPickLines
            ScrollView {
                LazyVStack(spacing: 0) {
                    if store.sideBySide {
                        ForEach(store.diffRows) { row in
                            if let l = row.full { line(l, pick) }
                            else {
                                HStack(alignment: .top, spacing: 0) {
                                    half(row.left, .old, pick)
                                    Color.primary.opacity(0.12).frame(width: 1)
                                    half(row.right, .new, pick)
                                }.fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    } else { ForEach(diff.lines) { line($0, pick) } }
                }.padding(.bottom, 12)
            }
        }
    }
}

extension DiffBody {
    fileprivate func line(_ l: DiffLine, _ pick: Bool, _ side: LineView.Side = .both) -> some View {
        LineView(line: l, spans: store.diffColors[l.id] ?? [], side: side, pickable: pick, picked: pick && l.isChange && store.isPicked(l)) {
            store.toggle(lines: l.kind == .hunk ? diff.changes(inHunk: l.id) : [l.id])
        }.equatable()
    }
    @ViewBuilder fileprivate func half(_ l: DiffLine?, _ side: LineView.Side, _ pick: Bool) -> some View {
        if let l { line(l, pick, side).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top) }
        else { Color.primary.opacity(0.04).frame(maxWidth: .infinity, maxHeight: .infinity) }
    }
}

extension CodeSpan.Kind {
    var color: Color {
        switch self {
        case .keyword: .pink
        case .string: .orange
        case .comment: .secondary
        case .number: .purple
        case .type: .teal
        }
    }
}

struct LineView: View, Equatable {
    enum Side { case both, old, new }
    let line: DiffLine, spans: [CodeSpan], side: Side, pickable: Bool, picked: Bool
    let toggle: () -> Void
    static func == (a: LineView, b: LineView) -> Bool { a.line == b.line && a.spans == b.spans && a.side == b.side && a.pickable == b.pickable && a.picked == b.picked }

    private var tint: Color { line.kind == .add ? .green : (line.kind == .del ? .red : .clear) }
    private var text: AttributedString {
        var s = AttributedString(line.text.isEmpty ? " " : line.text)
        let count = line.text.count
        for c in spans where c.range.upperBound <= count {
            let a = s.index(s.startIndex, offsetByCharacters: c.range.lowerBound), b = s.index(a, offsetByCharacters: c.range.count)
            s[a..<b].foregroundColor = c.kind.color
        }
        if let e = line.emphasis, e.upperBound <= count {
            let a = s.index(s.startIndex, offsetByCharacters: e.lowerBound), b = s.index(s.startIndex, offsetByCharacters: e.upperBound)
            s[a..<b].backgroundColor = tint.opacity(0.32)
        }
        return s
    }

    var body: some View {
        if line.kind == .hunk {
            HStack(spacing: 0) {
                Text(line.text).foregroundStyle(.secondary).lineLimit(1).padding(.leading, 12)
                Spacer(minLength: 8)
                if pickable { Button("Toggle block", action: toggle).buttonStyle(.link).font(.caption).padding(.trailing, 12) }
            }.font(.system(size: 11, design: .monospaced)).frame(height: 26).background(Color.accentColor.opacity(0.07))
        } else {
            HStack(alignment: .top, spacing: 0) {
                gutter
                Text(line.kind == .add ? "+" : (line.kind == .del ? "−" : " ")).foregroundStyle(tint).frame(width: 18)
                Text(text).foregroundStyle(line.kind == .note ? .secondary : .primary).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true).padding(.trailing, 10)
            }
            .font(.system(size: 12, design: .monospaced)).padding(.vertical, 1)
            .frame(maxHeight: side == .both ? nil : .infinity, alignment: .top)
            .background(tint.opacity(0.11))
        }
    }

    @ViewBuilder private var gutter: some View {
        let numbers = HStack(spacing: 0) {
            if side != .new { Text(line.old.map(String.init) ?? "").frame(width: 38, alignment: .trailing) }
            if side != .old { Text(line.new.map(String.init) ?? "").frame(width: 38, alignment: .trailing) }
        }
        .padding(.trailing, 6).font(.system(size: 10.5, design: .monospaced))
        .foregroundStyle(picked ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
        .frame(maxHeight: .infinity, alignment: .center)
        .background(picked ? Color.accentColor.opacity(0.32) : .clear)
        .contentShape(Rectangle())
        if pickable && line.isChange {
            Button(action: toggle) { numbers }.buttonStyle(.plain).help(picked ? "Leave this line out of the commit" : "Include this line in the commit")
                .accessibilityLabel("Line \(line.new ?? line.old ?? 0)").accessibilityValue(picked ? "included" : "left out")
        } else { numbers }
    }
}

struct ImageDiff: View {
    @EnvironmentObject var store: Store
    let file: FileChange, commit: Commit?
    @LocalState private var before: NSImage?
    @LocalState private var after: NSImage?

    var body: some View {
        HStack(spacing: 20) {
            if file.kind != .added { side("Before", before) }
            if file.kind != .deleted { side("After", after) }
        }
        .padding(20).frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: (commit?.sha ?? "") + "\(store.diff?.header.hashValue ?? 0)") {
            let g = store.git, old = file.oldPath ?? file.path
            if let c = commit {
                if let p = c.parents.first { before = await g.blob(old, at: p).flatMap { NSImage(data: $0) } }
                after = await g.blob(file.path, at: c.sha).flatMap { NSImage(data: $0) }
            } else {
                before = await g.blob(old, at: "HEAD").flatMap { NSImage(data: $0) }
                after = FileManager.default.contents(atPath: g.root + "/" + file.path).flatMap { NSImage(data: $0) }
            }
        }
    }
    private func side(_ t: String, _ i: NSImage?) -> some View {
        VStack(spacing: 8) {
            Text(t).font(.callout).foregroundStyle(.secondary)
            if let i {
                Image(nsImage: i).resizable().scaledToFit().frame(maxWidth: max(i.size.width, 32), maxHeight: max(i.size.height, 32))
                Text("\(i.representations.first?.pixelsWide ?? 0) × \(i.representations.first?.pixelsHigh ?? 0)").font(.caption).foregroundStyle(.secondary)
            } else { Text("No preview").foregroundStyle(.tertiary) }
        }
    }
}
