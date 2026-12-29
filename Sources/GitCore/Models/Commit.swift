import Foundation

public struct Commit: Identifiable, Hashable, Sendable {
    public var sha: String
    public var short: String
    public var author: String
    public var email: String
    public var date: Date
    public var parents: [String]
    public var tags: [String]
    public var subject: String
    public var body: String
    public var id: String { sha }
}
