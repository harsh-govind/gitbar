final class Report {
    private(set) var failures = 0

    func check(_ isOk: Bool, _ name: String) {
        print(isOk ? "  ok  \(name)" : "FAIL  \(name)")
        if !isOk { failures += 1 }
    }
}
