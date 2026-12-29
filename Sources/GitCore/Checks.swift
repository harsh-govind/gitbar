import Foundation

/// One entry of GitHub's statusCheckRollup: a check run, or an older-style commit status.
struct CheckEntry: Decodable {
    var name: String?, workflowName: String?, status: String?, conclusion: String?, startedAt: String?
    var context: String?, state: String?

    enum Result { case passed, failed, running }
    var result: Result {
        if let state {
            switch state { case "SUCCESS": return .passed; case "PENDING", "EXPECTED": return .running; default: return .failed }
        }
        guard status == "COMPLETED" else { return .running }
        return ["SUCCESS", "NEUTRAL", "SKIPPED"].contains(conclusion ?? "") ? .passed : .failed
    }
    var title: String { name ?? context ?? "Check" }
}

public struct Checks: Hashable, Sendable {
    public enum State: Sendable { case none, running, passed, failed }
    public var passed = 0, running = 0
    public var failed: [String] = []
    public init() {}

    init(_ entries: [CheckEntry]) {
        // Re-runs appear next to the runs they replace; only the newest counts.
        var newest: [String: CheckEntry] = [:]
        for e in entries {
            let key = (e.workflowName ?? "") + "/" + e.title
            if let old = newest[key], (old.startedAt ?? "") > (e.startedAt ?? "") { continue }
            newest[key] = e
        }
        for e in newest.values {
            switch e.result {
            case .passed: passed += 1
            case .running: running += 1
            case .failed: failed.append(e.title)
            }
        }
        failed.sort()
    }

    public var state: State {
        if !failed.isEmpty { return .failed }
        return running > 0 ? .running : (passed > 0 ? .passed : .none)
    }
    public var summary: String {
        [failed.isEmpty ? nil : "\(failed.count) failed (\(failed.joined(separator: ", ")))",
         running > 0 ? "\(running) running" : nil,
         passed > 0 ? "\(passed) passed" : nil].compactMap { $0 }.joined(separator: ", ")
    }
}

/// Remembers which pull requests had checks running, to tell when they finish.
public struct CheckWatch: Sendable {
    private var running: [String: Set<Int>] = [:]
    public init() {}
    public var repositories: [String] { Array(running.keys) }

    /// Records the latest state and returns the author's pull requests whose checks have just finished.
    public mutating func update(_ repo: String, _ list: [PullRequest], author: String) -> [PullRequest] {
        let mine = list.filter { $0.author.login == author }
        let before = running[repo] ?? []
        let now = Set(mine.filter { $0.checks.running > 0 }.map(\.number))
        running[repo] = now.isEmpty ? nil : now
        return mine.filter { before.contains($0.number) && !now.contains($0.number) && $0.checks.state != .none }
    }
}
