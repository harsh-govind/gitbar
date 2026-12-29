extension FileDiff {
    public func highlighted(path: String) -> [Int: [CodeSpan]] {
        guard let lang = Language(path: path), lines.count <= Defaults.maxHighlightedLines else {
            return [:]
        }
        var old = Language.Carry()
        var new = Language.Carry()
        var out: [Int: [CodeSpan]] = [:]
        for l in lines {
            guard l.text.count <= Defaults.maxHighlightedLength else { continue }
            switch l.kind {
            case .hunk:
                old = .init()
                new = .init()
            case .del: out[l.id] = lang.spans(l.text, &old)
            case .add: out[l.id] = lang.spans(l.text, &new)
            case .context:
                _ = lang.spans(l.text, &old)
                out[l.id] = lang.spans(l.text, &new)
            case .note: break
            }
        }
        return out
    }
}
