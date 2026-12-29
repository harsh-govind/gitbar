import Foundation

public struct CommitMessage: Equatable, Sendable {
    public var summary: String
    public var details: String
    public var coAuthors: [CoAuthor]

    public init(summary: String = "", details: String = "", coAuthors: [CoAuthor] = []) {
        self.summary = summary
        self.details = details
        self.coAuthors = coAuthors
    }

    public init(parsing text: String) {
        let parts = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: "\n", maxSplits: 1).map(String.init)
        self.init(summary: parts.first ?? "", body: parts.count > 1 ? parts[1] : "")
    }

    public init(summary: String, body: String) {
        var lines = body.trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: "\n")
        let start = lines.lastIndex(where: \.isEmpty).map { $0 + 1 } ?? 0
        let authors = lines[start...].compactMap(CoAuthor.init(line:))
        lines = lines[..<start] + lines[start...].filter { CoAuthor(line: $0) == nil }
        self.init(
            summary: summary,
            details: lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines),
            coAuthors: authors
        )
    }

    public var text: String {
        let details = details.trimmingCharacters(in: .whitespacesAndNewlines)
        let trailers = coAuthors.map(\.line).joined(separator: "\n")
        let body = [details, trailers].filter { !$0.isEmpty }
            .joined(separator: endsWithTrailers(details) ? "\n" : "\n\n")
        return body.isEmpty ? summary : summary + "\n\n" + body
    }

    public func absorbing(_ others: [CommitMessage]) -> CommitMessage {
        let texts = [details] + others.flatMap { [$0.summary, $0.details] }
        let authors = (coAuthors + others.flatMap(\.coAuthors)).reduce(into: [CoAuthor]()) {
            list,
            author in
            if !list.contains(where: { $0.id == author.id }) { list.append(author) }
        }
        return CommitMessage(
            summary: summary,
            details: texts.filter { !$0.isEmpty }.joined(separator: "\n\n"),
            coAuthors: authors
        )
    }

    private func endsWithTrailers(_ details: String) -> Bool {
        let last = details.components(separatedBy: "\n\n").last ?? ""
        return !last.isEmpty
            && last.components(separatedBy: "\n").allSatisfy {
                $0.range(of: #"^[A-Za-z]+(-[A-Za-z]+)+: \S"#, options: .regularExpression) != nil
            }
    }
}
