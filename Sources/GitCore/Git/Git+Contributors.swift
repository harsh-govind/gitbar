import Foundation

extension Git {
    public func contributors(limit: Int) async -> [CoAuthor] {
        let me = await config("user.email")?.lowercased()
        let format = "--format=%aN%x1f%aE"
        let log = await Self.exec(["log", "--all", "-n", "2000", format], cwd: root)
        var seen: Set<String> = []
        let people = log.text.split(separator: "\n").compactMap { row -> CoAuthor? in
            let fields = row.split(separator: "\u{1f}").map(String.init)
            guard fields.count == 2, let author = CoAuthor(name: fields[0], email: fields[1]),
                author.id != me, seen.insert(author.id).inserted
            else { return nil }
            return author
        }
        return Array(people.prefix(limit))
    }
}
