import GitCore
import SwiftUI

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
                            HStack(spacing: 6) {
                                PathLabel(file: f)
                                Spacer(minLength: 4)
                                KindIcon(kind: f.kind)
                            }
                            .tag(f.path)
                            .listRowSeparator(.hidden)
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .environment(\.defaultMinListRowHeight, 26)
                    .frame(width: 190)
                    .contextMenu(forSelectionType: String.self) { p in
                        if let p = p.first {
                            if let e = store.editor {
                                Button("Open in \(e.name)") { store.openInEditor(p) }
                            }
                            Button("Copy path") { store.copy(p) }
                        }
                    }
                    Divider()
                    if let f = store.diffFile, let d = store.diff {
                        VStack(spacing: 0) {
                            DiffHeader(file: f, diff: d)
                            DiffBody(file: f, diff: d, commit: c).id(c.sha + f.path)
                        }
                    } else {
                        Color.clear
                    }
                }
            }
        } else {
            Empty(icon: "clock", title: "No commit selected", text: "")
        }
    }

    private func header(_ c: Commit) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(c.subject)
                .font(.headline)
                .textSelection(.enabled)
                .lineLimit(3)
            if !c.body.isEmpty {
                ScrollView {
                    Text(c.body)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 80).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 12) {
                Text(c.author).help(c.email)
                Text(c.date.formatted(date: .abbreviated, time: .shortened))
                Button {
                    store.copy(c.sha)
                } label: {
                    Label(c.short, systemImage: "doc.on.doc").monospaced()
                }
                .buttonStyle(.plain)
                .help("Copy SHA")
                Text(
                    "\(store.commitFiles.count) \(store.commitFiles.count == 1 ? "file" : "files")"
                )
                ForEach(c.tags, id: \.self) { TagLabel(text: $0) }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
    }
}
