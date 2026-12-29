public struct CodeSpan: Equatable, Sendable {
    public enum Kind: Sendable { case keyword, string, comment, number, type }
    public var range: Range<Int>
    public var kind: Kind
}
