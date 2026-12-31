import Foundation

let report = Report()
let fixture = try await Fixture()

do {
    try await testCommits(report, fixture)
    try await testPartialCommits(report, fixture)
    try await testFailedCommits(report, fixture)
    try await testNewFileCommits(report, fixture)
    try await testCommitMessages(report)
    try await testUndoAndDiscard(report, fixture)
    try await testMerges(report, fixture)
    try await testConflictBlocks(report)
    try await testCompare(report)
    try await testCherryPicks(report)
    try await testRebases(report, fixture)
    try await testStashes(report, fixture)
    try await testSync(report, fixture)
    try await testRemoteBranches(report, fixture)
    try await testWorktrees(report, fixture)
    try await testChecks(report, fixture)
    try await testDiffOptions(report)
    try await testHighlighting(report, fixture)
    try await testSideBySide(report, fixture)
    try await testUpdates(report, fixture)
    try await testUpdateInstall(report)
    try await testRewrites(report, fixture)
    try await testRewriteConflicts(report, fixture)
    try await testRepositories(report, fixture)
} catch {
    report.check(false, "unexpected error: \(error.localizedDescription)")
}

fixture.remove()
print(report.failures == 0 ? "\nAll passed" : "\n\(report.failures) failed")
exit(report.failures == 0 ? 0 : 1)
