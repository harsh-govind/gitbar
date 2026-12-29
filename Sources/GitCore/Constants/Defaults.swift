import Foundation

enum Defaults {
    static let git = "/usr/bin/git"
    static let searchPath = [
        "/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin",
    ]
    static let loginShellTimeout: TimeInterval = 8
    static let maxHighlightedLines = 8000
    static let maxHighlightedLength = 2000
}
