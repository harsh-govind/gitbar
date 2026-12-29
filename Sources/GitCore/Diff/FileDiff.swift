import Foundation

public struct FileDiff: Equatable, Sendable {
    public var header: [Data] = []
    public var lines: [DiffLine] = []
    public var options = DiffOptions()
    public var isBinary = false
    public var canSelectLines = true
    public var added: Int { lines.lazy.filter { $0.kind == .add }.count }
    public var removed: Int { lines.lazy.filter { $0.kind == .del }.count }
    public init() {}

    public init(parsing data: Data, options: DiffOptions = DiffOptions()) {
        self.options = options
        var rows = data.split(separator: 10, omittingEmptySubsequences: false).map { Data($0) }
        if rows.last?.isEmpty == true { rows.removeLast() }
        var inHunk = false
        var old = 0
        var new = 0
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
                if t.hasPrefix("Binary files ") || t.hasPrefix("GIT binary patch") {
                    isBinary = true
                }
                if t.hasPrefix("deleted file") || t.hasPrefix("rename ") || t.hasPrefix("copy ")
                    || t.contains(" 160000")
                {
                    canSelectLines = false
                }
                continue
            }
            let body = Self.decode(row.dropFirst())
            switch first {
            case UInt8(ascii: " "):
                add(.context, row, body, old, new)
                old += 1
                new += 1
            case UInt8(ascii: "+"):
                add(.add, row, body, nil, new)
                new += 1
            case UInt8(ascii: "-"):
                add(.del, row, body, old, nil)
                old += 1
            case UInt8(ascii: "\\"): add(.note, row, "No newline at end of file", nil, nil)
            default:
                canSelectLines = false
                inHunk = false
            }
        }
        markEmphasis()
    }

    private mutating func add(_ k: DiffLine.Kind, _ raw: Data, _ text: String, _ o: Int?, _ n: Int?)
    {
        lines.append(DiffLine(id: lines.count, kind: k, raw: raw, text: text, old: o, new: n))
    }

    private static func decode<D: DataProtocol>(_ d: D) -> String {
        var s = String(bytes: d, encoding: .utf8) ?? String(bytes: d, encoding: .isoLatin1) ?? ""
        if s.unicodeScalars.last == "\r" { s.unicodeScalars.removeLast() }
        return s.replacingOccurrences(of: "\t", with: "    ")
    }

    static func hunkStart(_ s: String) -> (Int, Int)? {
        let p = s.split(separator: " ")
        guard p.count >= 3 else { return nil }
        func n(_ x: Substring) -> Int? { Int(x.dropFirst().prefix(while: { $0 != "," })) }
        guard let a = n(p[1]), let b = n(p[2]) else { return nil }
        return (a, b)
    }
}
