import Foundation

public struct DiffLine: Identifiable, Equatable, Sendable {
    public enum Kind: Sendable { case hunk, context, add, del, note }
    public let id: Int
    public let kind: Kind
    public let raw: Data
    public let text: String
    public let old: Int?
    public let new: Int?
    /// Character range that differs from the paired line.
    public var emphasis: Range<Int>?
    public var isChange: Bool { kind == .add || kind == .del }
}

public struct FileDiff: Equatable, Sendable {
    public var header: [Data] = []
    public var lines: [DiffLine] = []
    public var isBinary = false
    /// False when the diff can't be rebuilt line by line (typechange, deletion, rename, submodule).
    public var canSelectLines = true
    public var added: Int { lines.lazy.filter { $0.kind == .add }.count }
    public var removed: Int { lines.lazy.filter { $0.kind == .del }.count }
    public init() {}

    public init(parsing data: Data) {
        var rows = data.split(separator: 10, omittingEmptySubsequences: false).map { Data($0) }
        if rows.last?.isEmpty == true { rows.removeLast() }
        var inHunk = false, old = 0, new = 0
        for row in rows {
            let first = row.first
            if first == UInt8(ascii: "@"), row.starts(with: Data("@@ ".utf8)) {
                let text = Self.decode(row)
                guard let h = Self.hunkStart(text) else { continue }
                (old, new) = h
                inHunk = true
                add(.hunk, row, text, nil, nil)
                continue
            }
            guard inHunk else {
                header.append(row)
                let t = Self.decode(row)
                if t.hasPrefix("Binary files ") || t.hasPrefix("GIT binary patch") { isBinary = true }
                if t.hasPrefix("deleted file") || t.hasPrefix("rename ") || t.hasPrefix("copy ") || t.contains(" 160000") { canSelectLines = false }
                continue
            }
            let body = Self.decode(row.dropFirst())
            switch first {
            case UInt8(ascii: " "): add(.context, row, body, old, new); old += 1; new += 1
            case UInt8(ascii: "+"): add(.add, row, body, nil, new); new += 1
            case UInt8(ascii: "-"): add(.del, row, body, old, nil); old += 1
            case UInt8(ascii: "\\"): add(.note, row, "No newline at end of file", nil, nil)
            default: canSelectLines = false; inHunk = false   // a second file section
            }
        }
        markEmphasis()
    }

    private mutating func add(_ k: DiffLine.Kind, _ raw: Data, _ text: String, _ o: Int?, _ n: Int?) {
        lines.append(DiffLine(id: lines.count, kind: k, raw: raw, text: text, old: o, new: n))
    }

    private static func decode<D: DataProtocol>(_ d: D) -> String {
        var s = String(bytes: d, encoding: .utf8) ?? String(bytes: d, encoding: .isoLatin1) ?? ""
        if s.unicodeScalars.last == "\r" { s.unicodeScalars.removeLast() }
        return s.replacingOccurrences(of: "\t", with: "    ")
    }

    private static func hunkStart(_ s: String) -> (Int, Int)? {
        let p = s.split(separator: " ")
        guard p.count >= 3 else { return nil }
        func n(_ x: Substring) -> Int? { Int(x.dropFirst().prefix(while: { $0 != "," })) }
        guard let a = n(p[1]), let b = n(p[2]) else { return nil }
        return (a, b)
    }

    private mutating func markEmphasis() {
        var i = 0
        while i < lines.count {
            guard lines[i].kind == .del else { i += 1; continue }
            let d0 = i
            while i < lines.count, lines[i].kind == .del { i += 1 }
            let a0 = i
            while i < lines.count, lines[i].kind == .add { i += 1 }
            guard a0 - d0 == i - a0, a0 - d0 <= 50 else { continue }
            for k in 0..<(a0 - d0) {
                let a = Array(lines[d0 + k].text), b = Array(lines[a0 + k].text)
                guard a.count < 1000, b.count < 1000 else { continue }
                var pre = 0
                while pre < min(a.count, b.count), a[pre] == b[pre] { pre += 1 }
                var suf = 0
                while suf < min(a.count, b.count) - pre, a[a.count - 1 - suf] == b[b.count - 1 - suf] { suf += 1 }
                guard pre + suf > 0, a[..<pre].contains(where: { !$0.isWhitespace }) || suf > 0 else { continue }
                if pre < a.count - suf { lines[d0 + k].emphasis = pre..<(a.count - suf) }
                if pre < b.count - suf { lines[a0 + k].emphasis = pre..<(b.count - suf) }
            }
        }
    }

    /// Line ids belonging to the hunk whose header is `id`.
    public func changes(inHunk id: Int) -> [Int] {
        lines[(id + 1)...].prefix(while: { $0.kind != .hunk }).filter(\.isChange).map(\.id)
    }

    /// A patch holding every change except the lines in `excluded`.
    public func patch(excluding excluded: Set<Int>) -> Data {
        var out = Data()
        func put(_ d: Data) { out.append(d); out.append(10) }
        header.forEach(put)
        var delta = 0, i = 0
        while i < lines.count {
            guard lines[i].kind == .hunk, let (oldStart, _) = Self.hunkStart(lines[i].text) else { i += 1; continue }
            i += 1
            var body: [Data] = [], o = 0, n = 0, changed = false, kept = true
            while i < lines.count, lines[i].kind != .hunk {
                let l = lines[i]; i += 1
                switch l.kind {
                case .context: body.append(l.raw); o += 1; n += 1; kept = true
                case .add:
                    kept = !excluded.contains(l.id)
                    if kept { body.append(l.raw); n += 1; changed = true }
                case .del:
                    kept = true; o += 1
                    if excluded.contains(l.id) { body.append(Data([32]) + l.raw.dropFirst()); n += 1 }
                    else { body.append(l.raw); changed = true }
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
