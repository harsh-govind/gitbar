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
        let squashed = items.dropFirst().map {
            CommitMessage(summary: $0.commit.subject, body: $0.commit.body)
        }
        let message = CommitMessage(summary: first.trimmed, body: first.commit.body)
            .absorbing(squashed)
            .text
        return RewriteGroup(commits: items.map(\.id), message: message)
    }
}
