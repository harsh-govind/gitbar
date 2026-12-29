import Foundation

public enum ConflictPart: Equatable, Sendable {
    case text(Data)
    case block(ConflictBlock)
}
