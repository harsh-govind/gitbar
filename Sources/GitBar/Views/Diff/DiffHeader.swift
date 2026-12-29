import GitCore
import SwiftUI

struct DiffHeader: View {
    @EnvironmentObject var store: Store
    let file: FileChange, diff: FileDiff
    var body: some View {
        HStack(spacing: 8) {
            KindIcon(kind: file.kind)
            if let o = file.oldPath {
                Text(o)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Image(systemName: "arrow.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            PathLabel(file: file).textSelection(.enabled)
            Spacer(minLength: 8)
            if !diff.lines.isEmpty {
                Text("+\(diff.added)").foregroundStyle(.green)
                Text("−\(diff.removed)").foregroundStyle(.red)
            }
            if file.kind != .conflicted || store.conflictFile == nil { DiffTools() }
        }
        .font(.callout.monospacedDigit())
        .padding(.horizontal, 14)
        .frame(height: 34)
        .overlay(alignment: .bottom) { Divider() }
    }
}
