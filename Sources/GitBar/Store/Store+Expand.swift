import GitCore

extension Store {
    var canExpandDiff: Bool {
        guard let diff, let diffFile, !diff.isBinary, !diff.showsWholeFile else { return false }
        return diffFile.kind != .added && diffFile.kind != .deleted
            && diff.options.context < Limits.contextSteps.last!
    }

    func options(for file: FileChange) -> DiffOptions {
        DiffOptions(
            ignoresWhitespace: hidesWhitespace,
            context: expanded?.key == expansionKey(file)
                ? expanded!.context : DiffOptions.defaultContext
        )
    }

    func expandDiff(hunk id: Int) {
        guard let diff, let diffFile, canExpandDiff,
            let next = Limits.contextSteps.first(where: { $0 > diff.options.context })
        else { return }
        expanded = ExpandedDiff(
            key: expansionKey(diffFile),
            context: next,
            changeIndex: diff.changeIndex(inHunk: id) ?? 0
        )
        loadDiff()
    }

    private func expansionKey(_ file: FileChange) -> String {
        (tab == .history ? commitSpan?.id ?? "" : "changes") + ":" + file.path
    }
}
