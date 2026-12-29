public enum GitOperation: String, Sendable {
    case merge, rebase
    case cherryPick = "cherry-pick"
    case revert
    public var title: String {
        switch self {
        case .merge: "Merge"
        case .rebase: "Rebase"
        case .cherryPick: "Cherry-pick"
        case .revert: "Revert"
        }
    }
}
