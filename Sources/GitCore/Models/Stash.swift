import Foundation

public struct Stash: Identifiable, Hashable, Sendable {
    public var ref: String
    public var sha: String
    public var date: Date
    public var message: String
    public var id: String { sha }
}
