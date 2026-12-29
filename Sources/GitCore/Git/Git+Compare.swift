import Foundation

extension Git {
    public func compare(with ref: String) async throws -> BranchComparison {
        let counts = try await run(["rev-list", "--left-right", "--count", "HEAD...\(ref)", "--"])
            .text.split(whereSeparator: \.isWhitespace).compactMap { Int($0) }
        guard counts.count == 2 else { throw GitError("Couldn't compare these branches.") }
        return BranchComparison(ahead: counts[0], behind: counts[1])
    }
}
