import Foundation
import GitCore

struct TidyItem: Identifiable, Equatable {
    let commit: Commit
    var subject: String
    var squash = false

    var id: String { commit.sha }
    var trimmed: String { subject.trimmingCharacters(in: .whitespaces) }
    var isEdited: Bool { squash || subject != commit.subject }

    static func groups(_ items: [TidyItem]) -> [RewriteGroup] {
        var groups: [[TidyItem]] = []
        for item in items.reversed() {
            if item.squash, !groups.isEmpty {
                groups[groups.count - 1].append(item)
            } else {
                groups.append([item])
            }
        }
        return groups.map(combine)
    }

    private static func combine(_ items: [TidyItem]) -> RewriteGroup {
        let first = items[0]
        guard items.count > 1 || first.trimmed != first.commit.subject else {
            return RewriteGroup(commits: [first.id])
        }
        let squashed = items.dropFirst().flatMap { [$0.commit.subject, $0.commit.body] }
        let message = ([first.trimmed, first.commit.body] + squashed)
            .filter { !$0.isEmpty }
            .joined(separator: "\n\n")
        return RewriteGroup(commits: items.map(\.id), message: message)
    }
}
