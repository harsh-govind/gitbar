import Foundation

public struct DiffLine: Identifiable, Equatable, Sendable {
    public enum Kind: Sendable { case hunk, context, add, del, note }
    public let id: Int
    public let kind: Kind
    public let raw: Data
    public let text: String
    public let old: Int?
    public let new: Int?
    public var emphasis: Range<Int>?
    public var isChange: Bool { kind == .add || kind == .del }
}
