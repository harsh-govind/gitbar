import AppKit

struct Repo: Identifiable, Hashable {
    let path: String
    var id: String { path }
    var name: String { (path as NSString).lastPathComponent }
    var folder: String {
        ((path as NSString).deletingLastPathComponent as NSString).abbreviatingWithTildeInPath
    }
    var exists: Bool { FileManager.default.fileExists(atPath: path) }
}
