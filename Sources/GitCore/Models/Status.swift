public struct Status: Equatable, Sendable {
    public var oid: String?
    public var branch: String?
    public var upstream: String?
    public var ahead = 0
    public var behind = 0
    public var files: [FileChange] = []
    public init() {}
}
