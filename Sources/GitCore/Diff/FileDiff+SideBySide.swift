public struct DiffRow: Identifiable, Equatable, Sendable {
    public var id: Int
    public var full: DiffLine?
    public var left: DiffLine?
    public var right: DiffLine?
}

extension FileDiff {
    public var sideBySide: [DiffRow] {
        var rows: [DiffRow] = []
        var dels: [DiffLine] = []
        var adds: [DiffLine] = []
        func flush() {
            for i in 0..<max(dels.count, adds.count) {
                let l = i < dels.count ? dels[i] : nil
                let r = i < adds.count ? adds[i] : nil
                rows.append(DiffRow(id: (l ?? r)!.id, left: l, right: r))
            }
            dels = []
            adds = []
        }
        for l in lines {
            switch l.kind {
            case .del:
                if !adds.isEmpty { flush() }
                dels.append(l)
            case .add: adds.append(l)
            case .context:
                flush()
                rows.append(DiffRow(id: l.id, left: l, right: l))
            case .hunk, .note:
                flush()
                rows.append(DiffRow(id: l.id, full: l))
            }
        }
        flush()
        return rows
    }
}
