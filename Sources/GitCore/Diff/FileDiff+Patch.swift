import Foundation

extension FileDiff {
    public func changes(inHunk id: Int) -> [Int] {
        lines[(id + 1)...].prefix(while: { $0.kind != .hunk }).filter(\.isChange).map(\.id)
    }

    public func patch(excluding excluded: Set<Int>) -> Data {
        var out = Data()
        func put(_ d: Data) {
            out.append(d)
            out.append(10)
        }
        header.forEach(put)
        var delta = 0
        var i = 0
        while i < lines.count {
            guard lines[i].kind == .hunk, let (oldStart, _) = Self.hunkStart(lines[i].text) else {
                i += 1
                continue
            }
            i += 1
            var body: [Data] = []
            var o = 0
            var n = 0
            var changed = false
            var kept = true
            while i < lines.count, lines[i].kind != .hunk {
                let l = lines[i]
                i += 1
                switch l.kind {
                case .context:
                    body.append(l.raw)
                    o += 1
                    n += 1
                    kept = true
                case .add:
                    kept = !excluded.contains(l.id)
                    if kept {
                        body.append(l.raw)
                        n += 1
                        changed = true
                    }
                case .del:
                    kept = true
                    o += 1
                    if excluded.contains(l.id) {
                        body.append(Data([32]) + l.raw.dropFirst())
                        n += 1
                    } else {
                        body.append(l.raw)
                        changed = true
                    }
                case .note: if kept { body.append(l.raw) }
                case .hunk: break
                }
            }
            guard changed else { continue }
            let newStart = max(0, oldStart + delta + (o == 0 ? 1 : 0) - (n == 0 ? 1 : 0))
            put(Data("@@ -\(oldStart),\(o) +\(newStart),\(n) @@".utf8))
            body.forEach(put)
            delta += n - o
        }
        return out
    }
}
