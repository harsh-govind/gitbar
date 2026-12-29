import Foundation

enum AppInfo {
    static let version: String? =
        Bundle.main.bundleIdentifier == nil
        ? nil : Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
}
