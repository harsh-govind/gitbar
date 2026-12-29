import Foundation

struct ConflictParser {
    private let lines: [Data]
    private var index = 0

    init(_ data: Data) {
        var lines: [Data] = []
        var start = data.startIndex
        while start < data.endIndex {
            let end = data[start...].firstIndex(of: 10).map { $0 + 1 } ?? data.endIndex
            lines.append(Data(data[start..<end]))
            start = end
        }
        self.lines = lines
    }

    mutating func parse() -> [ConflictPart]? {
        var parts: [ConflictPart] = []
        var text = Data()
        while index < lines.count {
            guard label(of: "<<<<<<<") != nil else {
                text.append(lines[index])
                index += 1
                continue
            }
            guard let block = parseBlock(id: parts.count) else { return nil }
            if !text.isEmpty { parts.append(.text(text)) }
            text = Data()
            parts.append(.block(block))
        }
        guard !parts.isEmpty else { return nil }
        if !text.isEmpty { parts.append(.text(text)) }
        return parts
    }

    private mutating func parseBlock(id: Int) -> ConflictBlock? {
        let start = index
        guard let oursLabel = label(of: "<<<<<<<") else { return nil }
        index += 1
        let ours = take(until: ["|||||||", "======="])
        if label(of: "|||||||") != nil {
            index += 1
            _ = take(until: ["======="])
        }
        guard label(of: "=======") != nil else { return nil }
        index += 1
        let theirs = take(until: [">>>>>>>"])
        guard let theirsLabel = label(of: ">>>>>>>") else { return nil }
        index += 1
        return ConflictBlock(
            id: id,
            line: start + 1,
            raw: lines[start..<index].reduce(Data(), +),
            ours: ours,
            theirs: theirs,
            oursLabel: oursLabel,
            theirsLabel: theirsLabel
        )
    }

    private mutating func take(until markers: [String]) -> Data {
        var content = Data()
        while index < lines.count, !markers.contains(where: { label(of: $0) != nil }) {
            content.append(lines[index])
            index += 1
        }
        return content
    }

    private func label(of marker: String) -> String? {
        guard index < lines.count, lines[index].starts(with: Data(marker.utf8)) else { return nil }
        let rest = String(decoding: lines[index].dropFirst(marker.count), as: UTF8.self)
        guard rest.first.map({ $0.isWhitespace }) ?? true else { return nil }
        return rest.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
