public struct HostedRepo: Identifiable, Decodable, Hashable, Sendable {
    public var nameWithOwner: String
    public var isPrivate: Bool
    public var url: String
    public var id: String { nameWithOwner }
}
