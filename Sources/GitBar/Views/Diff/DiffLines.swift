import GitCore
import SwiftUI

struct DiffLines: View {
    @EnvironmentObject var store: Store
    let diff: FileDiff
    let isCommitted: Bool

    private var canPick: Bool { !isCommitted && store.canPickLines }

    var body: some View {
        ScrollViewReader { proxy in
            lines.onChange(of: diff) { scrollToExpanded(proxy) }
        }
    }

    private var lines: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                if store.sideBySide {
                    ForEach(store.diffRows) { row($0) }
                } else {
                    ForEach(diff.lines) { line($0) }
                }
            }
            .padding(.bottom, 12)
        }
    }

    private func scrollToExpanded(_ proxy: ScrollViewProxy) {
        guard let expanded = store.expanded, diff.options.context == expanded.context,
            let change = diff.change(at: expanded.changeIndex)
        else { return }
        let row = store.diffRows.first { $0.left?.id == change || $0.right?.id == change }
        proxy.scrollTo(store.sideBySide ? row?.id ?? change : change, anchor: .center)
    }

    @ViewBuilder private func row(_ row: DiffRow) -> some View {
        if let full = row.full {
            line(full)
        } else {
            HStack(alignment: .top, spacing: 0) {
                half(row.left, side: .old)
                Color.primary.opacity(0.12).frame(width: 1)
                half(row.right, side: .new)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private func half(_ content: DiffLine?, side: DiffSide) -> some View {
        if let content {
            line(content, side: side)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        } else {
            Color.primary.opacity(0.04).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder private func line(_ line: DiffLine, side: DiffSide = .both) -> some View {
        if line.kind == .hunk {
            HunkHeader(
                text: line.text,
                isPickable: canPick,
                expand: store.canExpandDiff ? { store.expandDiff(hunk: line.id) } : nil
            ) {
                store.toggle(lines: diff.changes(inHunk: line.id))
            }
        } else {
            LineView(
                line: line,
                spans: store.diffColors[line.id] ?? [],
                side: side,
                isPickable: canPick && line.isChange,
                isPicked: canPick && line.isChange && store.isPicked(line)
            ) {
                store.toggle(lines: [line.id])
            }
            .equatable()
        }
    }
}
