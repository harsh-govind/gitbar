enum MenuBarStatus: String, CaseIterable, Identifiable {
    case off, dot, count
    var id: String { rawValue }
    var label: String {
        switch self {
        case .off: "Icon only"
        case .dot: "Icon with a dot"
        case .count: "Icon with a count"
        }
    }

    static var saved: MenuBarStatus {
        Preferences.value(.menuBarStatus).flatMap(MenuBarStatus.init) ?? .dot
    }
}
