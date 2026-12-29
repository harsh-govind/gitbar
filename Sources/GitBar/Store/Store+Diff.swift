import GitCore

extension Store {
    var diffOptions: DiffOptions { DiffOptions(ignoresWhitespace: hidesWhitespace) }

    func loadDiff() {
        diffTask?.cancel()
        let g = git
        let file: FileChange?
        let c: Commit?
        if tab == .history {
            c = commit
            file = commitFiles.first { $0.path == commitFile }
        } else {
            c = nil
            file = selection.count == 1 ? status.files.first { $0.path == selection.first } : nil
        }
        loadConflict(tab == .changes ? file : nil)
        guard let file else {
            diff = nil
            diffFile = nil
            return
        }
        let options = diffOptions
        diffTask = Task {
            do {
                let d =
                    if let c {
                        try await g.diff(file, in: c, options: options)
                    } else {
                        try await g.diff(file, options: options)
                    }
                guard !Task.isCancelled else { return }
                if c == nil, !options.ignoresWhitespace { carryPartial(file.path, to: d) }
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

    func carryPartial(_ path: String, to d: FileDiff) {
        guard let p = partial[path], p.diff != d else { return }
        var left = p.diff.lines.filter { p.excluded.contains($0.id) }.map(\.raw)
        var ids: Set<Int> = []
        for l in d.lines where l.isChange {
            if let i = left.firstIndex(of: l.raw) {
                left.remove(at: i)
                ids.insert(l.id)
            }
        }
        setPartial(path, d, ids)
    }
}
