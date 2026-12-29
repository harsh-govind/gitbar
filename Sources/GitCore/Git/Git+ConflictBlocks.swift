import Foundation

extension Git {
    public func conflictFile(_ path: String) -> ConflictFile? {
        FileManager.default.contents(atPath: root + "/" + path).flatMap(ConflictFile.init)
    }

    public func resolve(
        _ path: String,
        shown: ConflictFile,
        choices: [Int: ConflictChoice]
    ) async throws {
        let location = URL(fileURLWithPath: root + "/" + path)
        guard try Data(contentsOf: location) == shown.original else {
            throw GitError("\(path) changed since you opened it. Check it and choose again.")
        }
        try shown.resolved(with: choices).write(to: location)
        if shown.blocks.allSatisfy({ choices[$0.id] != nil }) { try await markResolved([path]) }
    }
}
