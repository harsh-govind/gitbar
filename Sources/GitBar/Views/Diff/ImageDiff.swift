import GitCore
import SwiftUI

struct ImageDiff: View {
    @EnvironmentObject var store: Store
    let file: FileChange, span: CommitSpan?
    @LocalState private var before: NSImage?
    @LocalState private var after: NSImage?

    var body: some View {
        HStack(spacing: 20) {
            if file.kind != .added { side("Before", before) }
            if file.kind != .deleted { side("After", after) }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: (span?.id ?? "") + "\(store.diff?.header.hashValue ?? 0)") {
            let g = store.git
            let old = file.oldPath ?? file.path
            if let span {
                if let p = span.oldest.parents.first {
                    before = await g.blob(old, at: p).flatMap { NSImage(data: $0) }
                }
                after = await g.blob(file.path, at: span.newest.sha).flatMap { NSImage(data: $0) }
            } else {
                before = await g.blob(old, at: "HEAD").flatMap { NSImage(data: $0) }
                after = FileManager.default.contents(atPath: g.root + "/" + file.path).flatMap {
                    NSImage(data: $0)
                }
            }
        }
    }
    private func side(_ t: String, _ i: NSImage?) -> some View {
        VStack(spacing: 8) {
            Text(t)
                .font(.callout)
                .foregroundStyle(.secondary)
            if let i {
                Image(nsImage: i)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: max(i.size.width, 32), maxHeight: max(i.size.height, 32))
                Text(
                    "\(i.representations.first?.pixelsWide ?? 0) × \(i.representations.first?.pixelsHigh ?? 0)"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            } else {
                Text("No preview").foregroundStyle(.tertiary)
            }
        }
    }
}
