import Foundation

extension FileDiff {
    public var showsWholeFile: Bool {
        guard lines.lazy.filter({ $0.kind == .hunk }).count == 1,
            let first = lines.dropFirst().first, (first.old ?? 1) == 1, (first.new ?? 1) == 1
        else { return false }
        return lines.reversed().prefix { !$0.isChange }.count < options.context
    }

    private struct Occurrence: Hashable {
        let raw: Data
        let count: Int
    }

    private var changeOccurrences: [(id: Int, occurrence: Occurrence)] {
        var seen: [Data: Int] = [:]
        return lines.filter(\.isChange).map { line in
            seen[line.raw, default: 0] += 1
            return (line.id, Occurrence(raw: line.raw, count: seen[line.raw]!))
        }
    }

    public func carry(_ excluded: Set<Int>, from old: FileDiff) -> Set<Int> {
        let wanted = Set(
            old.changeOccurrences.filter { excluded.contains($0.id) }.map(\.occurrence)
        )
        return Set(changeOccurrences.filter { wanted.contains($0.occurrence) }.map(\.id))
    }

    public func changeIndex(inHunk id: Int) -> Int? {
        guard let first = changes(inHunk: id).first else { return nil }
        return lines.lazy.filter(\.isChange).firstIndex { $0.id == first }.map { index in
            lines[..<index].lazy.filter(\.isChange).count
        }
    }

    public func change(at index: Int) -> Int? {
        let changes = lines.filter(\.isChange)
        return changes.indices.contains(index) ? changes[index].id : nil
    }
}
