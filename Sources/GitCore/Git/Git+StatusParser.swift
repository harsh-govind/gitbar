import Foundation

extension Git {
    static func parseStatus(_ data: Data) -> Status {
        var s = Status()
        var byPath: [String: Int] = [:]
        var hasAB = false
        var it = data.split(separator: 0).map { String(decoding: $0, as: UTF8.self) }.makeIterator()
        func put(_ f: FileChange) {
            if let i = byPath[f.path] {
                s.files[i].kind = .modified
                s.files[i].untracked = false
            } else {
                byPath[f.path] = s.files.count
                s.files.append(f)
            }
        }
        while let rec = it.next() {
            if rec.hasPrefix("# ") {
                let p = rec.split(separator: " ", maxSplits: 2).map(String.init)
                guard p.count == 3 else { continue }
                switch p[1] {
                case "branch.oid": s.oid = p[2] == "(initial)" ? nil : p[2]
                case "branch.head": s.branch = p[2] == "(detached)" ? nil : p[2]
                case "branch.upstream": s.upstream = p[2]
                case "branch.ab":
                    hasAB = true
                    let ab = p[2].split(separator: " ")
                    s.ahead = Int(ab[0].dropFirst()) ?? 0
                    s.behind = Int(ab[1].dropFirst()) ?? 0
                default: break
                }
                continue
            }
            switch rec.first {
            case "?":
                put(FileChange(path: String(rec.dropFirst(2)), kind: .added, untracked: true))
            case "1":
                let p = rec.split(separator: " ", maxSplits: 8).map(String.init)
                guard p.count == 9 else { continue }
                let x = p[1].first!
                let y = p[1].last!
                if x == "A" && y == "D" { continue }
                var f = FileChange(
                    path: p[8],
                    kind: y == "D" || x == "D"
                        ? .deleted : (x == "A" || y == "A" ? .added : .modified)
                )
                f.submodule = p[2].hasPrefix("S")
                put(f)
            case "2":
                let p = rec.split(separator: " ", maxSplits: 9).map(String.init)
                let old = it.next()
                guard p.count == 10 else { continue }
                if p[1].last == "D" {
                    if let old { put(FileChange(path: old, kind: .deleted)) }
                } else if p[8].hasPrefix("C") {
                    put(FileChange(path: p[9], kind: .added))
                } else {
                    put(FileChange(path: p[9], oldPath: old, kind: .renamed))
                }
            case "u":
                let p = rec.split(separator: " ", maxSplits: 10).map(String.init)
                guard p.count == 11 else { continue }
                var f = FileChange(path: p[10], kind: .conflicted)
                f.conflict = p[1]
                put(f)
            default: break
            }
        }
        if !hasAB { s.upstream = nil }
        s.files.sort { $0.path.localizedStandardCompare($1.path) == .orderedAscending }
        return s
    }
}
