import GitCore

struct RepoBadge: Equatable {
    var changes = 0, ahead = 0, behind = 0, conflicts = 0
    var branch: String?
    var isWaiting: Bool { changes > 0 || ahead > 0 }
    init() {}
    init(_ s: Status) {
        changes = s.files.count
        ahead = s.ahead
        behind = s.behind
        branch = s.branch
        conflicts = s.files.filter { $0.kind == .conflicted }.count
    }
}
