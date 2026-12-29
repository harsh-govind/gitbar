import Foundation
import GitCore

enum UpdateFeed {
    static var url: URL {
        #if DEBUG
            if let path = ProcessInfo.processInfo.environment["GITBAR_FEED"] {
                return URL(fileURLWithPath: path, isDirectory: true)
            }
        #endif
        return Updates.feed
    }
}
