import Foundation

public struct ConflictFile: Equatable, Sendable {
    public let original: Data
    public let parts: [ConflictPart]

    public var blocks: [ConflictBlock] {
        parts.compactMap { if case .block(let block) = $0 { block } else { nil } }
    }

    public init?(parsing data: Data) {
        var parser = ConflictParser(data)
        guard let parts = parser.parse() else { return nil }
        original = data
        self.parts = parts
    }

    public func resolved(with choices: [Int: ConflictChoice]) -> Data {
        parts.reduce(into: Data()) { result, part in
            switch part {
            case .text(let text): result.append(text)
            case .block(let block):
                result.append(choices[block.id].map(block.content) ?? block.raw)
            }
        }
    }
}
