public struct PullRequest: Identifiable, Decodable, Hashable, Sendable {
    public struct Author: Decodable, Hashable, Sendable { public var login: String }
    public var number: Int
    public var title: String
    public var headRefName: String
    public var isDraft: Bool
    public var url: String
    public var author: Author
    public var checks: Checks
    public var id: Int { number }

    enum Key: String, CodingKey {
        case number, title, headRefName, isDraft, url, author, statusCheckRollup
    }
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: Key.self)
        number = try c.decode(Int.self, forKey: .number)
        title = try c.decode(String.self, forKey: .title)
        headRefName = try c.decode(String.self, forKey: .headRefName)
        isDraft = try c.decode(Bool.self, forKey: .isDraft)
        url = try c.decode(String.self, forKey: .url)
        author = try c.decode(Author.self, forKey: .author)
        checks = Checks(try c.decodeIfPresent([CheckEntry].self, forKey: .statusCheckRollup) ?? [])
    }
}
