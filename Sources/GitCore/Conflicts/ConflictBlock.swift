import Foundation

public enum ConflictChoice: Hashable, Sendable { case ours, theirs, both }

public struct ConflictBlock: Identifiable, Equatable, Sendable {
    public let id: Int
    public let line: Int
    public let raw: Data
    public let ours: Data
    public let theirs: Data
    public let oursLabel: String
    public let theirsLabel: String

    func content(for choice: ConflictChoice) -> Data {
        switch choice {
        case .ours: ours
        case .theirs: theirs
        case .both: ours + theirs
        }
    }
}
