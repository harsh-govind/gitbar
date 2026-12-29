import GitCore

extension Store {
    enum Check { case on, off, mixed }

    func check(_ f: FileChange) -> Check {
        excluded.contains(f.path) ? .off : (partial[f.path] == nil ? .on : .mixed)
    }

    var allCheck: Check {
        let on = status.files.filter { !excluded.contains($0.path) }.count
        return on == 0 ? .off : (on == status.files.count && partial.isEmpty ? .on : .mixed)
    }

    func toggle(_ f: FileChange) {
        let paths = selection.contains(f.path) ? selection : [f.path]
        let include = check(f) != .on
        for p in paths { partial[p] = nil }
        if include { excluded.subtract(paths) } else { excluded.formUnion(paths) }
    }

    func toggleAll() {
        let include = allCheck != .on
        partial = [:]
        excluded = include ? [] : Set(status.files.map(\.path))
    }

    var canPickLines: Bool {
        guard tab == .changes, operation == nil, let d = diff, let f = diffFile else {
            return false
        }
        return d.canSelectLines && !d.options.ignoresWhitespace && !d.isBinary
            && (f.kind == .modified || f.kind == .added)
            && !f.submodule
    }

    func isPicked(_ line: DiffLine) -> Bool {
        guard let f = diffFile, !excluded.contains(f.path) else { return false }
        return partial[f.path]?.excluded.contains(line.id) != true
    }

    func toggle(lines ids: [Int]) {
        guard let d = diff, let f = diffFile, !ids.isEmpty else { return }
        let all = Set(d.lines.filter(\.isChange).map(\.id))
        var out = excluded.contains(f.path) ? all : partial[f.path]?.excluded ?? []
        if out.isDisjoint(with: ids) { out.formUnion(ids) } else { out.subtract(ids) }
        setPartial(f.path, d, out)
    }

    func setPartial(_ path: String, _ d: FileDiff, _ out: Set<Int>) {
        partial[path] = nil
        excluded.remove(path)
        if out.isEmpty { return }
        if out.count == d.lines.filter(\.isChange).count {
            excluded.insert(path)
        } else {
            partial[path] = PartialPick(diff: d, excluded: out)
        }
    }
}
