import Foundation

enum PreferenceKey: String {
    case repos, selected, pinned, editor, terminal, menuBarStatus, checksUpdates, notifiesChecks
    case drafts, sideBySide, hidesWhitespace, shortcut, lastUpdateCheck, cloneFolder, width, height
}

enum Preferences {
    static func value<T>(_ key: PreferenceKey) -> T? {
        UserDefaults.standard.object(forKey: key.rawValue) as? T
    }

    static func set(_ value: Any?, for key: PreferenceKey) {
        UserDefaults.standard.set(value, forKey: key.rawValue)
    }
}
