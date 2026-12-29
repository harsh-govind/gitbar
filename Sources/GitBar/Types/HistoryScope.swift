enum HistoryScope: Hashable {
    case behind, ahead, all

    func range(for ref: String?) -> String {
        guard let ref else { return "HEAD" }
        switch self {
        case .behind: return "HEAD..\(ref)"
        case .ahead: return "\(ref)..HEAD"
        case .all: return ref
        }
    }
}
