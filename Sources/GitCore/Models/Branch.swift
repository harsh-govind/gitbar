import Foundation

public struct Branch: Identifiable, Hashable, Sendable {
    public var ref: String
    public var name: String
    public var isRemote: Bool
    public var isHead: Bool
    public var worktree: String?
    public var upstream: String?
    public var upstreamRemote: String?
    public var upstreamRef: String?
    public var date: Date
    public var subject: String
    public var id: String { ref }
    public var shortName: String {
        isRemote ? String(name.drop(while: { $0 != "/" }).dropFirst()) : name
    }
    public var remote: String? { isRemote ? String(name.prefix(while: { $0 != "/" })) : nil }
}
