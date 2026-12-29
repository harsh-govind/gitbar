import GitCore

extension Store {
    func loadDiff() {
        diffTask?.cancel()
        let g = git
        let file: FileChange?
        let span: CommitSpan?
        if tab == .history {
            span = commitSpan
            file = commitFiles.first { $0.path == commitFile }
        } else {
            span = nil
            file = selection.count == 1 ? status.files.first { $0.path == selection.first } : nil
        }
        loadConflict(tab == .changes ? file : nil)
        guard let file else {
            diff = nil
            diffFile = nil
            return
        }
        let options = options(for: file)
        diffTask = Task {
            do {
                let d =
                    if let span {
                        try await g.diff(file, in: span, options: options)
                    } else {
                        try await g.diff(file, options: options)
                    }
                guard !Task.isCancelled else { return }
                if span == nil, !options.ignoresWhitespace { carryPartial(file.path, to: d) }
                guard diff != d || diffFile != file else { return }
                let (colors, rows) = await Task.detached {
                    (d.highlighted(path: file.path), d.sideBySide)
                }.value
                guard !Task.isCancelled else { return }
                diffColors = colors
                diffRows = rows
                diff = d
                diffFile = file
            } catch {
                guard !Task.isCancelled else { return }
                diff = FileDiff()
                diffFile = file
            }
        }
    }

    func carryPartial(_ path: String, to diff: FileDiff) {
        guard let pick = partial[path], pick.diff != diff else { return }
        setPartial(path, diff, diff.carry(pick.excluded, from: pick.diff))
    }
}
