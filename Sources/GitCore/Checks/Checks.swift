public struct Checks: Hashable, Sendable {
    public enum State: Sendable { case none, running, passed, failed }
    public var passed = 0, running = 0
    public var failed: [String] = []
    public init() {}

    init(_ entries: [CheckEntry]) {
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
        [
            failed.isEmpty ? nil : "\(failed.count) failed (\(failed.joined(separator: ", ")))",
            running > 0 ? "\(running) running" : nil,
            passed > 0 ? "\(passed) passed" : nil,
        ].compactMap { $0 }.joined(separator: ", ")
    }
}
