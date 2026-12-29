import Foundation

enum Timing {
    static let badgeRefresh: TimeInterval = 120
    static let checkPolling: TimeInterval = 60
    static let checkLookup: TimeInterval = 600
    static let checksAfterPush: TimeInterval = 300
    static let backgroundFetch: TimeInterval = 600
    static let updateCheck: TimeInterval = 86_400
    static let reopenGuard: TimeInterval = 0.3
    static let notice: Duration = .seconds(3)
}
