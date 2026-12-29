struct CheckEntry: Decodable {
    var name: String?, workflowName: String?, status: String?, conclusion: String?,
        startedAt: String?
    var context: String?, state: String?

    enum Result { case passed, failed, running }
    var result: Result {
        if let state {
            switch state {
            case "SUCCESS": return .passed
            case "PENDING", "EXPECTED": return .running
            default: return .failed
            }
        }
        guard status == "COMPLETED" else { return .running }
        return ["SUCCESS", "NEUTRAL", "SKIPPED"].contains(conclusion ?? "") ? .passed : .failed
    }
    var title: String { name ?? context ?? "Check" }
}
