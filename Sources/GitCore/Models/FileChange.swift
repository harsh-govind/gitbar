import Foundation

public enum ChangeKind: String, Sendable { case added, modified, deleted, renamed, conflicted }

public struct FileChange: Identifiable, Hashable, Sendable {
    public var path: String
    public var oldPath: String?
    public var kind: ChangeKind
    public var untracked = false
    public var submodule = false
    public var conflict = ""
    public var id: String { path }
    public var name: String { (path as NSString).lastPathComponent }
    public var dir: String { (path as NSString).deletingLastPathComponent }
    public init(path: String, oldPath: String? = nil, kind: ChangeKind, untracked: Bool = false) {
        self.path = path
        self.oldPath = oldPath
        self.kind = kind
        self.untracked = untracked
    }
}
