import Foundation

public struct CoAuthor: Identifiable, Hashable, Sendable {
    static let trailer = "Co-authored-by:"

    public let name: String
    public let email: String

    public var id: String { email.lowercased() }
    var line: String { "\(Self.trailer) \(name) <\(email)>" }

    public init?(name: String, email: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let isValid =
            !name.isEmpty && email.contains("@")
            && !(name + email).contains { "<>".contains($0) || $0.isNewline }
            && !email.contains(" ")
        guard isValid else { return nil }
        self.name = name
        self.email = email
    }

    init?(line: String) {
        guard line.lowercased().hasPrefix(Self.trailer.lowercased()), line.hasSuffix(">"),
            let open = line.lastIndex(of: "<")
        else { return nil }
        let start = line.index(line.startIndex, offsetBy: Self.trailer.count)
        guard start <= open else { return nil }
        self.init(
            name: String(line[start..<open]),
            email: String(line[line.index(after: open)...].dropLast())
        )
    }
}
